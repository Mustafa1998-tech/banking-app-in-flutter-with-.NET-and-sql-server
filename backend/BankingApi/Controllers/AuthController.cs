using BankingApi.Data;
using BankingApi.Dtos;
using BankingApi.Security;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BankingApi.Controllers
{
    [ApiController]
    [Route("api/auth")]
    public class AuthController : ControllerBase
    {
        private readonly BankingDbContext _context;
        private readonly PasswordHasher _passwordHasher;
        private readonly JwtTokenService _tokenService;
        private readonly JwtOptions _jwtOptions;

        public AuthController(
            BankingDbContext context,
            PasswordHasher passwordHasher,
            JwtTokenService tokenService,
            Microsoft.Extensions.Options.IOptions<JwtOptions> jwtOptions)
        {
            _context = context;
            _passwordHasher = passwordHasher;
            _tokenService = tokenService;
            _jwtOptions = jwtOptions.Value;
        }

        [AllowAnonymous]
        [HttpPost("login")]
        public async Task<ActionResult<LoginResponse>> Login(LoginRequest request)
        {
            var user = await _context.Users
                .AsNoTracking()
                .FirstOrDefaultAsync(u => u.Email == request.Email);

            if (user == null)
            {
                return Unauthorized("Invalid credentials");
            }

            var credential = await _context.UserCredentials
                .AsNoTracking()
                .FirstOrDefaultAsync(c => c.UserId == user.Id);

            if (credential == null)
            {
                return Unauthorized("Credentials not configured");
            }

            var valid = _passwordHasher.VerifyPassword(request.Password, credential.PasswordHash, credential.PasswordSalt);
            if (!valid)
            {
                return Unauthorized("Invalid credentials");
            }

            var token = _tokenService.CreateToken(user);

            return new LoginResponse
            {
                Token = token,
                UserId = user.Id,
                Name = user.Name,
                Email = user.Email,
                ExpiresInMinutes = _jwtOptions.DurationInMinutes
            };
        }

        [Authorize]
        [HttpGet("me")]
        public async Task<ActionResult<UserDto>> Me()
        {
            var userId = User.GetUserId();
            if (!userId.HasValue)
            {
                return Unauthorized();
            }

            var user = await _context.Users
                .AsNoTracking()
                .FirstOrDefaultAsync(u => u.Id == userId.Value);

            if (user == null)
            {
                return NotFound();
            }

            return new UserDto
            {
                Id = user.Id,
                Name = user.Name,
                Email = user.Email,
                Phone = user.Phone,
                CreatedAt = user.CreatedAt,
                IsVip = user.IsVip
            };
        }
    }
}
