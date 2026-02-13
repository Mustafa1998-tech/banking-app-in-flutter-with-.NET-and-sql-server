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
    [Route("api/users/{userId}/dashboard")]
    public class DashboardController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public DashboardController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<DashboardDto>> GetDashboard(int userId)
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

            var user = await _context.Users
                .AsNoTracking()
                .FirstOrDefaultAsync(u => u.Id == userId);

            if (user == null)
            {
                return NotFound();
            }

            var accounts = await _context.Accounts
                .AsNoTracking()
                .Where(a => a.UserId == userId)
                .OrderByDescending(a => a.IsPrimary)
                .ToListAsync();

            var cards = await _context.Cards
                .AsNoTracking()
                .Where(c => c.UserId == userId)
                .ToListAsync();

            var beneficiaries = await _context.Beneficiaries
                .AsNoTracking()
                .Where(b => b.UserId == userId)
                .OrderByDescending(b => b.CreatedAt)
                .Take(6)
                .ToListAsync();

            var upcomingBills = await _context.Bills
                .AsNoTracking()
                .Where(b => b.UserId == userId && !b.IsPaid)
                .OrderBy(b => b.DueDate)
                .Take(4)
                .ToListAsync();

            var recentTransactions = await _context.Transactions
                .AsNoTracking()
                .Where(t => t.UserId == userId)
                .OrderByDescending(t => t.Date)
                .Take(6)
                .ToListAsync();

            var services = await _context.Services
                .AsNoTracking()
                .Where(s => s.IsActive)
                .OrderBy(s => s.Id)
                .ToListAsync();

            var totalBalance = accounts.Sum(a => a.Balance);
            var periodStart = DateTime.UtcNow.AddDays(-30);

            var income = await _context.Transactions
                .AsNoTracking()
                .Where(t => t.UserId == userId && t.Date >= periodStart && t.Amount > 0)
                .SumAsync(t => t.Amount);

            var expense = await _context.Transactions
                .AsNoTracking()
                .Where(t => t.UserId == userId && t.Date >= periodStart && t.Amount < 0)
                .SumAsync(t => -t.Amount);

            var upcomingBillsTotal = upcomingBills.Sum(b => b.Amount);

            var dashboard = new DashboardDto
            {
                User = new UserDto
                {
                    Id = user.Id,
                    Name = user.Name,
                    Email = user.Email,
                    Phone = user.Phone,
                    CreatedAt = user.CreatedAt,
                    IsVip = user.IsVip
                },
                Summary = new SummaryDto
                {
                    TotalBalance = totalBalance,
                    Income = income,
                    Expense = expense,
                    Net = income - expense,
                    UpcomingBillsTotal = upcomingBillsTotal
                },
                Accounts = accounts.Select(a => new AccountDto
                {
                    Id = a.Id,
                    Name = a.Name,
                    Iban = a.Iban,
                    Balance = a.Balance,
                    Currency = a.Currency,
                    IsPrimary = a.IsPrimary
                }).ToList(),
                Cards = cards.Select(c => new CardDto
                {
                    Id = c.Id,
                    AccountId = c.AccountId,
                    MaskedNumber = MaskCardNumber(c.CardNumber),
                    HolderName = c.HolderName,
                    Expiry = c.ExpiryDate.ToString("MM/yy"),
                    Type = c.Type,
                    ThemeStart = c.ThemeStart,
                    ThemeEnd = c.ThemeEnd,
                    IsActive = c.IsActive
                }).ToList(),
                UpcomingBills = upcomingBills.Select(b => new BillDto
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
                }).ToList(),
                RecentTransactions = recentTransactions.Select(t => new TransactionDto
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
                }).ToList(),
                Beneficiaries = beneficiaries.Select(b => new BeneficiaryDto
                {
                    Id = b.Id,
                    Name = b.Name,
                    BankName = b.BankName,
                    AccountNumber = b.AccountNumber,
                    Color = b.Color
                }).ToList(),
                Services = services.Select(s => new ServiceDto
                {
                    Id = s.Id,
                    Title = s.Title,
                    Icon = s.Icon,
                    Color = s.Color
                }).ToList()
            };

            return dashboard;
        }

        private static string MaskCardNumber(string number)
        {
            if (string.IsNullOrWhiteSpace(number))
            {
                return string.Empty;
            }

            var trimmed = new string(number.Where(char.IsDigit).ToArray());
            if (trimmed.Length <= 4)
            {
                return number;
            }

            var lastFour = trimmed[^4..];
            return $"**** {lastFour}";
        }
    }
}
