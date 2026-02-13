using System.ComponentModel.DataAnnotations;

namespace BankingApi.Dtos
{
    public class UserDto
    {
        public int Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; }
        public bool IsVip { get; set; }
    }

    public class UpdateUserRequest
    {
        [Required]
        [MaxLength(120)]
        public string Name { get; set; } = string.Empty;

        [Required]
        [EmailAddress]
        [MaxLength(150)]
        public string Email { get; set; } = string.Empty;

        [MaxLength(30)]
        public string Phone { get; set; } = string.Empty;
    }

    public class AccountDto
    {
        public int Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public string Iban { get; set; } = string.Empty;
        public decimal Balance { get; set; }
        public string Currency { get; set; } = "SDG";
        public bool IsPrimary { get; set; }
    }

    public class CardDto
    {
        public int Id { get; set; }
        public int AccountId { get; set; }
        public string MaskedNumber { get; set; } = string.Empty;
        public string HolderName { get; set; } = string.Empty;
        public string Expiry { get; set; } = string.Empty;
        public string Type { get; set; } = string.Empty;
        public string ThemeStart { get; set; } = string.Empty;
        public string ThemeEnd { get; set; } = string.Empty;
        public bool IsActive { get; set; }
    }

    public class BeneficiaryDto
    {
        public int Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public string? BankName { get; set; }
        public string AccountNumber { get; set; } = string.Empty;
        public string Color { get; set; } = "#0A7F5A";
    }

    public class CreateBeneficiaryRequest
    {
        [Required]
        public int UserId { get; set; }

        [Required]
        [MaxLength(80)]
        public string Name { get; set; } = string.Empty;

        [MaxLength(80)]
        public string? BankName { get; set; }

        [Required]
        [MaxLength(34)]
        public string AccountNumber { get; set; } = string.Empty;

        [MaxLength(10)]
        public string Color { get; set; } = "#0A7F5A";
    }

    public class ServiceDto
    {
        public int Id { get; set; }
        public string Title { get; set; } = string.Empty;
        public string Icon { get; set; } = string.Empty;
        public string Color { get; set; } = "#0A7F5A";
    }

    public class BillDto
    {
        public int Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public string IconName { get; set; } = string.Empty;
        public string Color { get; set; } = string.Empty;
        public string Category { get; set; } = string.Empty;
        public bool IsPaid { get; set; }
        public DateTime DueDate { get; set; }
        public DateTime? PaidDate { get; set; }
    }

    public class PayBillRequest
    {
        [Required]
        public int UserId { get; set; }

        public int? AccountId { get; set; }
    }

    public class TransactionDto
    {
        public int Id { get; set; }
        public int? AccountId { get; set; }
        public string Title { get; set; } = string.Empty;
        public decimal Amount { get; set; }
        public string IconName { get; set; } = string.Empty;
        public string Color { get; set; } = string.Empty;
        public DateTime Date { get; set; }
        public string Type { get; set; } = string.Empty;
        public string Category { get; set; } = string.Empty;
        public string? Description { get; set; }
        public string? Reference { get; set; }
        public string Status { get; set; } = string.Empty;
    }

    public class CreateTransactionRequest
    {
        [Required]
        public int UserId { get; set; }

        public int? AccountId { get; set; }

        [Required]
        [MaxLength(120)]
        public string Title { get; set; } = string.Empty;

        [Range(-1000000, 1000000)]
        public decimal Amount { get; set; }

        [MaxLength(50)]
        public string? IconName { get; set; }

        [MaxLength(20)]
        public string? Color { get; set; }

        [MaxLength(20)]
        public string? Type { get; set; }

        [MaxLength(50)]
        public string? Category { get; set; }

        [MaxLength(400)]
        public string? Description { get; set; }
    }

    public class TransferRequest
    {
        [Required]
        public int UserId { get; set; }

        [Required]
        public int FromAccountId { get; set; }

        [Required]
        public int BeneficiaryId { get; set; }

        [Range(1, 1000000)]
        public decimal Amount { get; set; }

        [MaxLength(200)]
        public string? Note { get; set; }
    }

    public class SummaryDto
    {
        public decimal TotalBalance { get; set; }
        public decimal Income { get; set; }
        public decimal Expense { get; set; }
        public decimal Net { get; set; }
        public decimal UpcomingBillsTotal { get; set; }
    }

    public class DashboardDto
    {
        public UserDto User { get; set; } = new UserDto();
        public SummaryDto Summary { get; set; } = new SummaryDto();
        public List<AccountDto> Accounts { get; set; } = new();
        public List<CardDto> Cards { get; set; } = new();
        public List<BillDto> UpcomingBills { get; set; } = new();
        public List<TransactionDto> RecentTransactions { get; set; } = new();
        public List<BeneficiaryDto> Beneficiaries { get; set; } = new();
        public List<ServiceDto> Services { get; set; } = new();
    }

    public class TransactionQuery
    {
        public int? UserId { get; set; }
        public string? Type { get; set; }
        public string? Category { get; set; }
        public string? Search { get; set; }
        public DateTime? From { get; set; }
        public DateTime? To { get; set; }
        public int Page { get; set; } = 1;
        public int PageSize { get; set; } = 20;
    }

    public class PagedResult<T>
    {
        public int Page { get; set; }
        public int PageSize { get; set; }
        public int TotalCount { get; set; }
        public IEnumerable<T> Items { get; set; } = new List<T>();
    }
}
