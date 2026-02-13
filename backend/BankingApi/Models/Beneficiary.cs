using System.ComponentModel.DataAnnotations;

namespace BankingApi.Models
{
    public class Beneficiary
    {
        public int Id { get; set; }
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

        public DateTime CreatedAt { get; set; }

        public User? User { get; set; }
    }
}
