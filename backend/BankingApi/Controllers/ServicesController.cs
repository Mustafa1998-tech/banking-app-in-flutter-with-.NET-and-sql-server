using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using BankingApi.Data;
using BankingApi.Dtos;

namespace BankingApi.Controllers
{
    [Authorize]
    [ApiController]
    [Route("api/services")]
    public class ServicesController : ControllerBase
    {
        private readonly BankingDbContext _context;

        public ServicesController(BankingDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<ServiceDto>>> GetServices()
        {
            var services = await _context.Services
                .AsNoTracking()
                .Where(s => s.IsActive)
                .OrderBy(s => s.Id)
                .Select(s => new ServiceDto
                {
                    Id = s.Id,
                    Title = s.Title,
                    Icon = s.Icon,
                    Color = s.Color
                })
                .ToListAsync();

            return services;
        }
    }
}
