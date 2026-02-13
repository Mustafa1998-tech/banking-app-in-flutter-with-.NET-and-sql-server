using System.ComponentModel.DataAnnotations;

namespace BankingApi.Models
{
    public class User
    {
        public int Id { get; set; }

        [Required]
        [MaxLength(120)]
        public string Name { get; set; } = string.Empty;

        [Required]
        [EmailAddress]
        [MaxLength(150)]
        public string Email { get; set; } = string.Empty;

        [MaxLength(30)]
        public string Phone { get; set; } = string.Empty;

        public DateTime CreatedAt { get; set; }
        public bool IsVip { get; set; }

        public ICollection<Account> Accounts { get; set; } = new List<Account>();
        public ICollection<Card> Cards { get; set; } = new List<Card>();
        public ICollection<Beneficiary> Beneficiaries { get; set; } = new List<Beneficiary>();
        public ICollection<Bill> Bills { get; set; } = new List<Bill>();
        public ICollection<Transaction> Transactions { get; set; } = new List<Transaction>();
        public UserCredential? Credential { get; set; }
    }
}
