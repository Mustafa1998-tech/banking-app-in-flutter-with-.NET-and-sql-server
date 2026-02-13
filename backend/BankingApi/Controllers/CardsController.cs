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
    [Route("api/users/{userId}/cards")]
    public class CardsController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public CardsController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<CardDto>>> GetCards(int userId)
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

            var cards = await _context.Cards
                .AsNoTracking()
                .Where(c => c.UserId == userId)
                .OrderByDescending(c => c.IsActive)
                .ThenBy(c => c.Id)
                .Select(c => new CardDto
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
                })
                .ToListAsync();

            return cards;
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
