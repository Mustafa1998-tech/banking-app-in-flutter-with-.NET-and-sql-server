using System.ComponentModel.DataAnnotations;

namespace BankingApi.Models
{
    public class Card
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int AccountId { get; set; }

        [Required]
        [MaxLength(19)]
        public string CardNumber { get; set; } = string.Empty;

        [Required]
        [MaxLength(120)]
        public string HolderName { get; set; } = string.Empty;

        public DateTime ExpiryDate { get; set; }

        [MaxLength(30)]
        public string Type { get; set; } = "Debit";

        [MaxLength(10)]
        public string ThemeStart { get; set; } = "#0A7F5A";

        [MaxLength(10)]
        public string ThemeEnd { get; set; } = "#0F5E46";

        public bool IsActive { get; set; } = true;

        public User? User { get; set; }
        public Account? Account { get; set; }
    }
}
