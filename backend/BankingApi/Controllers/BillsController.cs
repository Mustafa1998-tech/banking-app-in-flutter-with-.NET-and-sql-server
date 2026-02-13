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
    public class BillsController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public BillsController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<BillDto>>> GetBills()
        {
            var currentUserId = User.GetUserId();
            if (!currentUserId.HasValue)
            {
                return Unauthorized();
            }

            var bills = await _context.Bills
                .AsNoTracking()
                .Where(b => b.UserId == currentUserId.Value)
                .OrderBy(b => b.DueDate)
                .Select(b => new BillDto
                {
                    Id = b.Id,
                    Name = b.Name,
                    Amount = b.Amount,
                    IconName = b.IconName,
                    Color = b.Color,
                    Category = b.Category,
                    IsPaid = b.IsPaid,
                    DueDate = b.DueDate,
                    PaidDate = b.PaidDate
                })
                .ToListAsync();

            return bills;
        }

        [HttpGet("/api/users/{userId}/bills")]
        public async Task<ActionResult<IEnumerable<BillDto>>> GetUserBills(int userId)
        {
            var currentUserId = User.GetUserId();
            if (!currentUserId.HasValue)
            {
                return Unauthorized();
            }

            if (currentUserId.Value != userId)
            {
                return Forbid();
            }

            var userExists = await _context.Users.AnyAsync(u => u.Id == userId);
            if (!userExists)
            {
                return NotFound();
            }

            var bills = await _context.Bills
                .AsNoTracking()
                .Where(b => b.UserId == userId)
                .OrderBy(b => b.DueDate)
                .Select(b => new BillDto
                {
                    Id = b.Id,
                    Name = b.Name,
                    Amount = b.Amount,
                    IconName = b.IconName,
                    Color = b.Color,
                    Category = b.Category,
                    IsPaid = b.IsPaid,
                    DueDate = b.DueDate,
                    PaidDate = b.PaidDate
                })
                .ToListAsync();

            return bills;
        }

        [HttpPost("{id}/pay")]
        public async Task<IActionResult> PayBill(int id, PayBillRequest request)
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

            var bill = await _context.Bills.FindAsync(id);
            if (bill == null)
            {
                return NotFound();
            }

            if (bill.IsPaid)
            {
                return BadRequest("Bill is already paid");
            }

            if (bill.UserId != request.UserId)
            {
                return BadRequest("Bill does not belong to user");
            }

            var accountQuery = _context.Accounts.Where(a => a.UserId == request.UserId);
            var account = request.AccountId.HasValue
                ? await accountQuery.FirstOrDefaultAsync(a => a.Id == request.AccountId.Value)
                : await accountQuery.OrderByDescending(a => a.IsPrimary).FirstOrDefaultAsync();

            if (account == null)
            {
                return NotFound("Account not found");
            }

            if (account.Balance < bill.Amount)
            {
                return Conflict("Insufficient balance");
            }

            account.Balance -= bill.Amount;

            var transaction = new Transaction
            {
                UserId = request.UserId,
                AccountId = account.Id,
                Title = $"سداد فاتورة {bill.Name}",
                Amount = -bill.Amount,
                IconName = bill.IconName,
                Color = bill.Color,
                Date = DateTime.UtcNow,
                Type = "expense",
                Category = "bills",
                Description = $"Payment for {bill.Name}",
                Status = "Completed",
                Reference = $"BILL-{DateTime.UtcNow:yyyyMMddHHmmss}"
            };

            _context.Transactions.Add(transaction);

            bill.IsPaid = true;
            bill.PaidDate = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            return Ok(new { message = $"Bill {bill.Name} paid successfully" });
        }
    }
}
