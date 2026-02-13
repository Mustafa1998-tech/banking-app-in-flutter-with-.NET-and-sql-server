using BankingApi.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BankingApi.Controllers
{
    [Authorize]
    [ApiController]
    [Route("ops")]
    public class OpsController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public OpsController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpGet("stats")]
        public async Task<IActionResult> GetStats()
        {
            var totalUsers = await _context.Users.AsNoTracking().CountAsync();
            var totalTransactions = await _context.Transactions.AsNoTracking().CountAsync();
            var totalBeneficiaries = await _context.Beneficiaries.AsNoTracking().CountAsync();

            return Ok(new
            {
                totalUsers,
                totalTransactions,
                totalBeneficiaries
            });
        }
    }
}
