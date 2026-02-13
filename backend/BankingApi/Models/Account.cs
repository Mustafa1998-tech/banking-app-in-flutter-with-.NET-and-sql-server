using System.ComponentModel.DataAnnotations;

namespace BankingApi.Models
{
    public class Account
    {
        public int Id { get; set; }
        public int UserId { get; set; }

        [Required]
        [MaxLength(80)]
        public string Name { get; set; } = string.Empty;

        [Required]
        [MaxLength(34)]
        public string Iban { get; set; } = string.Empty;

        public decimal Balance { get; set; }

        [MaxLength(3)]
        public string Currency { get; set; } = "SDG";

        public bool IsPrimary { get; set; }
        public DateTime CreatedAt { get; set; }

        public User? User { get; set; }
        public ICollection<Card> Cards { get; set; } = new List<Card>();
        public ICollection<Transaction> Transactions { get; set; } = new List<Transaction>();
    }
}
