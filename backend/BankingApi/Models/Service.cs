using System.ComponentModel.DataAnnotations;

namespace BankingApi.Models
{
    public class Service
    {
        public int Id { get; set; }

        [Required]
        [MaxLength(60)]
        public string Title { get; set; } = string.Empty;

        [Required]
        [MaxLength(50)]
        public string Icon { get; set; } = string.Empty;

        [MaxLength(10)]
        public string Color { get; set; } = "#0A7F5A";

        public bool IsActive { get; set; } = true;
    }
}
