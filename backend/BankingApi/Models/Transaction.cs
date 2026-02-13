using System.ComponentModel.DataAnnotations;

namespace BankingApi.Models
{
    public class Transaction
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int? AccountId { get; set; }

        [Required]
        [MaxLength(120)]
        public string Title { get; set; } = string.Empty;

        public decimal Amount { get; set; }

        [MaxLength(50)]
        public string IconName { get; set; } = string.Empty;

        [MaxLength(20)]
        public string Color { get; set; } = string.Empty;

        public DateTime Date { get; set; }

        [MaxLength(20)]
        public string Type { get; set; } = "expense"; // income, expense, transfer

        [MaxLength(50)]
        public string Category { get; set; } = string.Empty;

        [MaxLength(400)]
        public string? Description { get; set; }

        [MaxLength(50)]
        public string? Reference { get; set; }

        [MaxLength(20)]
        public string Status { get; set; } = "Completed";

        public User? User { get; set; }
        public Account? Account { get; set; }
    }
}
