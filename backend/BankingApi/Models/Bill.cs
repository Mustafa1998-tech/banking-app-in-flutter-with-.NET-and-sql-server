using System.ComponentModel.DataAnnotations;

namespace BankingApi.Models
{
    public class Bill
    {
        public int Id { get; set; }
        public int UserId { get; set; }

        [Required]
        [MaxLength(80)]
        public string Name { get; set; } = string.Empty;

        public decimal Amount { get; set; }

        [MaxLength(50)]
        public string IconName { get; set; } = string.Empty;

        [MaxLength(20)]
        public string Color { get; set; } = string.Empty;

        [MaxLength(50)]
        public string Category { get; set; } = string.Empty;

        public bool IsPaid { get; set; }
        public DateTime DueDate { get; set; }
        public DateTime? PaidDate { get; set; }

        public User? User { get; set; }
    }
}
