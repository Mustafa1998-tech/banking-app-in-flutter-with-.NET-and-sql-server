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
    [Route("api")]
    public class BeneficiariesController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public BeneficiariesController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpGet("users/{userId}/beneficiaries")]
        public async Task<ActionResult<IEnumerable<BeneficiaryDto>>> GetBeneficiaries(int userId)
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

            var beneficiaries = await _context.Beneficiaries
                .AsNoTracking()
                .Where(b => b.UserId == userId)
                .OrderByDescending(b => b.CreatedAt)
                .Select(b => new BeneficiaryDto
                {
                    Id = b.Id,
                    Name = b.Name,
                    BankName = b.BankName,
                    AccountNumber = b.AccountNumber,
                    Color = b.Color
                })
                .ToListAsync();

            return beneficiaries;
        }

        [HttpPost("beneficiaries")]
        public async Task<ActionResult<BeneficiaryDto>> CreateBeneficiary(CreateBeneficiaryRequest request)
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

            var exists = await _context.Beneficiaries.AnyAsync(b =>
                b.UserId == request.UserId &&
                b.AccountNumber == request.AccountNumber);

            if (exists)
            {
                return Conflict("Beneficiary already exists");
            }

            var beneficiary = new Beneficiary
            {
                UserId = request.UserId,
                Name = request.Name,
                BankName = request.BankName,
                AccountNumber = request.AccountNumber,
                Color = request.Color,
                CreatedAt = DateTime.UtcNow
            };

            _context.Beneficiaries.Add(beneficiary);
            await _context.SaveChangesAsync();

            return CreatedAtAction(
                nameof(GetBeneficiaries),
                new { userId = request.UserId },
                new BeneficiaryDto
                {
                    Id = beneficiary.Id,
                    Name = beneficiary.Name,
                    BankName = beneficiary.BankName,
                    AccountNumber = beneficiary.AccountNumber,
                    Color = beneficiary.Color
                });
        }
    }
}
