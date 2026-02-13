using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using BankingApi.Data;
using BankingApi.Dtos;
using BankingApi.Security;

namespace BankingApi.Controllers
{
    [Authorize]
    [ApiController]
    [Route("api/users/{userId}/accounts")]
    public class AccountsController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public AccountsController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<AccountDto>>> GetAccounts(int userId)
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

            var accounts = await _context.Accounts
                .AsNoTracking()
                .Where(a => a.UserId == userId)
                .OrderByDescending(a => a.IsPrimary)
                .ThenBy(a => a.Name)
                .Select(a => new AccountDto
                {
                    Id = a.Id,
                    Name = a.Name,
                    Iban = a.Iban,
                    Balance = a.Balance,
                    Currency = a.Currency,
                    IsPrimary = a.IsPrimary
                })
                .ToListAsync();

            return accounts;
        }
    }
}
