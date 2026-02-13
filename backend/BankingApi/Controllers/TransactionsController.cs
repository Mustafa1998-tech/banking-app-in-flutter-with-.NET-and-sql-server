using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using BankingApi.Data;
using BankingApi.Models;
using BankingApi.Dtos;
using BankingApi.Security;

namespace BankingApi.Controllers
{
    [Authorize]
    [ApiController]
    [Route("api/[controller]")]
    public class TransactionsController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public TransactionsController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<PagedResult<TransactionDto>>> GetTransactions([FromQuery] TransactionQuery query)
        {
            var currentUserId = User.GetUserId();
            if (!currentUserId.HasValue)
            {
                return Unauthorized();
            }

            if (query.UserId.HasValue && query.UserId.Value != currentUserId.Value)
            {
                return Forbid();
            }

            query.UserId ??= currentUserId.Value;

            var transactionsQuery = _context.Transactions.AsNoTracking();

            if (query.UserId.HasValue)
            {
                transactionsQuery = transactionsQuery.Where(t => t.UserId == query.UserId.Value);
            }

            if (!string.IsNullOrWhiteSpace(query.Type))
            {
                transactionsQuery = transactionsQuery.Where(t => t.Type == query.Type);
            }

            if (!string.IsNullOrWhiteSpace(query.Category))
            {
                transactionsQuery = transactionsQuery.Where(t => t.Category == query.Category);
            }

            if (!string.IsNullOrWhiteSpace(query.Search))
            {
                var term = query.Search.Trim();
                transactionsQuery = transactionsQuery.Where(t =>
                    t.Title.Contains(term) ||
                    (t.Description != null && t.Description.Contains(term)));
            }

            if (query.From.HasValue)
            {
                transactionsQuery = transactionsQuery.Where(t => t.Date >= query.From.Value);
            }

            if (query.To.HasValue)
            {
                transactionsQuery = transactionsQuery.Where(t => t.Date <= query.To.Value);
            }

            var totalCount = await transactionsQuery.CountAsync();
            var page = Math.Max(1, query.Page);
            var pageSize = Math.Clamp(query.PageSize, 1, 100);

            var items = await transactionsQuery
                .OrderByDescending(t => t.Date)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .Select(t => new TransactionDto
                {
                    Id = t.Id,
                    AccountId = t.AccountId,
                    Title = t.Title,
                    Amount = t.Amount,
                    IconName = t.IconName,
                    Color = t.Color,
                    Date = t.Date,
                    Type = t.Type,
                    Category = t.Category,
                    Description = t.Description,
                    Reference = t.Reference,
                    Status = t.Status
                })
                .ToListAsync();

            return new PagedResult<TransactionDto>
            {
                Page = page,
                PageSize = pageSize,
                TotalCount = totalCount,
                Items = items
            };
        }

        [HttpPost]
        public async Task<ActionResult<TransactionDto>> CreateTransaction(CreateTransactionRequest request)
        {
            var currentUserId = User.GetUserId();
            if (!currentUserId.HasValue)
            {
                return Unauthorized();
            }

            if (currentUserId.Value != request.UserId)
            {
                return Forbid();
            }

            var userExists = await _context.Users.AnyAsync(u => u.Id == request.UserId);
            if (!userExists)
            {
                return NotFound("User not found");
            }

            var accountQuery = _context.Accounts.Where(a => a.UserId == request.UserId);
            var account = request.AccountId.HasValue
                ? await accountQuery.FirstOrDefaultAsync(a => a.Id == request.AccountId.Value)
                : await accountQuery.OrderByDescending(a => a.IsPrimary).FirstOrDefaultAsync();

            if (account == null)
            {
                return NotFound("Account not found");
            }

            if (request.Amount < 0 && account.Balance + request.Amount < 0)
            {
                return Conflict("Insufficient balance");
            }

            account.Balance += request.Amount;

            var transaction = new Transaction
            {
                UserId = request.UserId,
                AccountId = account.Id,
                Title = request.Title,
                Amount = request.Amount,
                IconName = request.IconName ?? "receipt_long",
                Color = request.Color ?? "blue",
                Date = DateTime.UtcNow,
                Type = string.IsNullOrWhiteSpace(request.Type)
                    ? (request.Amount >= 0 ? "income" : "expense")
                    : request.Type,
                Category = request.Category ?? string.Empty,
                Description = request.Description,
                Status = "Completed",
                Reference = $"MAN-{DateTime.UtcNow:yyyyMMddHHmmss}"
            };

            _context.Transactions.Add(transaction);
            await _context.SaveChangesAsync();

            return new TransactionDto
            {
                Id = transaction.Id,
                AccountId = transaction.AccountId,
                Title = transaction.Title,
                Amount = transaction.Amount,
                IconName = transaction.IconName,
                Color = transaction.Color,
                Date = transaction.Date,
                Type = transaction.Type,
                Category = transaction.Category,
                Description = transaction.Description,
                Reference = transaction.Reference,
                Status = transaction.Status
            };
        }

        [HttpDelete("{id}")]
        public async Task<IActionResult> DeleteTransaction(int id)
        {
            var transaction = await _context.Transactions.FindAsync(id);
            if (transaction == null)
            {
                return NotFound();
            }

            var currentUserId = User.GetUserId();
            if (!currentUserId.HasValue)
            {
                return Unauthorized();
            }

            if (transaction.UserId != currentUserId.Value)
            {
                return Forbid();
            }

            var account = transaction.AccountId.HasValue
                ? await _context.Accounts.FirstOrDefaultAsync(a => a.Id == transaction.AccountId.Value)
                : await _context.Accounts
                    .Where(a => a.UserId == transaction.UserId)
                    .OrderByDescending(a => a.IsPrimary)
                    .FirstOrDefaultAsync();

            if (account != null)
            {
                account.Balance -= transaction.Amount;
            }

            _context.Transactions.Remove(transaction);
            await _context.SaveChangesAsync();

            return NoContent();
        }
    }
}
