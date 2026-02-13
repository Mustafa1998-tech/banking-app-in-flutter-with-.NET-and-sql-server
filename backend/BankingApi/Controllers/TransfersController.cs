using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using BankingApi.Data;
using BankingApi.Dtos;
using BankingApi.Models;
using BankingApi.Security;

namespace BankingApi.Controllers
{
    [Authorize]
    [ApiController]
    [Route("api/transfers")]
    public class TransfersController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public TransfersController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpPost]
        public async Task<ActionResult<TransactionDto>> CreateTransfer(TransferRequest request)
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

            var account = await _context.Accounts
                .FirstOrDefaultAsync(a => a.Id == request.FromAccountId && a.UserId == request.UserId);

            if (account == null)
            {
                return NotFound("Source account not found");
            }

            var beneficiary = await _context.Beneficiaries
                .FirstOrDefaultAsync(b => b.Id == request.BeneficiaryId && b.UserId == request.UserId);

            if (beneficiary == null)
            {
                return NotFound("Beneficiary not found");
            }

            if (account.Balance < request.Amount)
            {
                return Conflict("Insufficient balance");
            }

            account.Balance -= request.Amount;

            var transaction = new Transaction
            {
                UserId = request.UserId,
                AccountId = account.Id,
                Title = $"تحويل إلى {beneficiary.Name}",
                Amount = -request.Amount,
                IconName = "send_rounded",
                Color = "green",
                Date = DateTime.UtcNow,
                Type = "transfer",
                Category = "transfer",
                Description = request.Note,
                Status = "Completed",
                Reference = $"TRX-{DateTime.UtcNow:yyyyMMddHHmmss}"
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
    }
}
