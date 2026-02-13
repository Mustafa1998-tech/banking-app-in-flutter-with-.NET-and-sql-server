using BankingApi.Models;
using BankingApi.Security;
using Microsoft.EntityFrameworkCore;

namespace BankingApi.Data
{
    public static class DbInitializer
    {
        public static async Task InitializeAsync(BankingDbContext context)
        {
            // Ensure UserCredentials table exists
            try
            {
                await context.Database.ExecuteSqlRawAsync(@"
                    IF NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = 'UserCredentials')
                    BEGIN
                        CREATE TABLE [UserCredentials] (
                            [Id] INT NOT NULL IDENTITY,
                            [UserId] INT NOT NULL,
                            [PasswordHash] NVARCHAR(200) NOT NULL,
                            [PasswordSalt] NVARCHAR(200) NOT NULL,
                            [CreatedAt] DATETIME2 NOT NULL,
                            [UpdatedAt] DATETIME2 NULL,
                            CONSTRAINT [PK_UserCredentials] PRIMARY KEY ([Id]),
                            CONSTRAINT [FK_UserCredentials_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
                        );
                        
                        CREATE UNIQUE INDEX [IX_UserCredentials_UserId] ON [UserCredentials] ([UserId]);
                    END");
            }
            catch (Exception ex)
            {
                // Table might already exist or there might be permission issues
                Console.WriteLine($"Note: UserCredentials table check: {ex.Message}");
            }

            var seedMode = (Environment.GetEnvironmentVariable("SEED_MODE") ?? string.Empty).Trim();
            var forceSeed = GetBoolEnv("SEED_FORCE");
            var resetSeed = GetBoolEnv("SEED_RESET");

            if (resetSeed)
            {
                await ClearDataAsync(context);
            }

            if (!forceSeed && !resetSeed && await context.Users.AnyAsync())
            {
                // Check if UserCredentials exist for existing users
                var usersWithoutCredentials = await context.Users
                    .Where(u => !context.UserCredentials.Any(uc => uc.UserId == u.Id))
                    .ToListAsync();
                
                if (usersWithoutCredentials.Any())
                {
                    var passwordHasher = new PasswordHasher();
                    foreach (var user in usersWithoutCredentials)
                    {
                        var defaultPassword = GetPasswordForUser(user.Id);
                        var (hash, salt) = passwordHasher.HashPassword(defaultPassword);
                        context.UserCredentials.Add(new UserCredential
                        {
                            UserId = user.Id,
                            PasswordHash = hash,
                            PasswordSalt = salt,
                            CreatedAt = DateTime.UtcNow
                        });
                    }
                    await context.SaveChangesAsync();
                    Console.WriteLine($"Created credentials for {usersWithoutCredentials.Count} existing users");
                }
                return;
            }

            if (seedMode.Equals("heavy", StringComparison.OrdinalIgnoreCase))
            {
                var options = SeedOptions.FromEnvironment();
                await SeedHeavyAsync(context, options);
                return;
            }

            await SeedDefaultAsync(context);
        }

        private static async Task SeedDefaultAsync(BankingDbContext context)
        {
            var now = DateTime.UtcNow;
            var passwordHasher = new PasswordHasher();

            var user = new User
            {
                Name = "مصطفى أحمد",
                Email = "mustafa@example.com",
                Phone = "+249912345678",
                CreatedAt = now.AddMonths(-12),
                IsVip = true
            };

            context.Users.Add(user);
            await context.SaveChangesAsync();

            var defaultPassword = GetPasswordForUser(1);
            var (hash, salt) = passwordHasher.HashPassword(defaultPassword);
            context.UserCredentials.Add(new UserCredential
            {
                UserId = user.Id,
                PasswordHash = hash,
                PasswordSalt = salt,
                CreatedAt = now
            });
            await context.SaveChangesAsync();

            var accounts = new List<Account>
            {
                new Account
                {
                    UserId = user.Id,
                    Name = "الحساب الجاري",
                    Iban = "SA230000000000001234",
                    Balance = 18250.75m,
                    Currency = "SDG",
                    IsPrimary = true,
                    CreatedAt = now.AddMonths(-10)
                },
                new Account
                {
                    UserId = user.Id,
                    Name = "حساب الادخار",
                    Iban = "SA230000000000005678",
                    Balance = 7250.50m,
                    Currency = "SDG",
                    IsPrimary = false,
                    CreatedAt = now.AddMonths(-8)
                }
            };

            context.Accounts.AddRange(accounts);
            await context.SaveChangesAsync();

            var cards = new List<Card>
            {
                new Card
                {
                    UserId = user.Id,
                    AccountId = accounts[0].Id,
                    CardNumber = "4532123456789012",
                    HolderName = "مصطفى أحمد",
                    ExpiryDate = new DateTime(now.Year + 2, 5, 1),
                    Type = "بطاقة بلاتينية",
                    ThemeStart = "#0A7F5A",
                    ThemeEnd = "#0F5E46",
                    IsActive = true
                },
                new Card
                {
                    UserId = user.Id,
                    AccountId = accounts[0].Id,
                    CardNumber = "4111111111111129",
                    HolderName = "مصطفى أحمد",
                    ExpiryDate = new DateTime(now.Year + 1, 11, 1),
                    Type = "بطاقة السفر",
                    ThemeStart = "#22303E",
                    ThemeEnd = "#0F1A24",
                    IsActive = true
                }
            };

            context.Cards.AddRange(cards);

            var beneficiaries = new List<Beneficiary>
            {
                new Beneficiary
                {
                    UserId = user.Id,
                    Name = "فهد الدوسري",
                    BankName = "الراجحي",
                    AccountNumber = "SA230000000000009034",
                    Color = "#0A7F5A",
                    CreatedAt = now.AddMonths(-6)
                },
                new Beneficiary
                {
                    UserId = user.Id,
                    Name = "سارة العتيبي",
                    BankName = "ساب",
                    AccountNumber = "SA230000000000007751",
                    Color = "#B79B5B",
                    CreatedAt = now.AddMonths(-4)
                },
                new Beneficiary
                {
                    UserId = user.Id,
                    Name = "عبدالله القحطاني",
                    BankName = "الأهلي",
                    AccountNumber = "SA230000000000006699",
                    Color = "#2B7CD3",
                    CreatedAt = now.AddMonths(-2)
                },
                new Beneficiary
                {
                    UserId = user.Id,
                    Name = "نورا الغامدي",
                    BankName = "الإنماء",
                    AccountNumber = "SA230000000000001188",
                    Color = "#546E7A",
                    CreatedAt = now.AddMonths(-1)
                }
            };

            context.Beneficiaries.AddRange(beneficiaries);

            var bills = new List<Bill>
            {
                new Bill
                {
                    UserId = user.Id,
                    Name = "الكهرباء",
                    Amount = 145.00m,
                    IconName = "lightbulb",
                    Color = "orange",
                    Category = "utilities",
                    IsPaid = false,
                    DueDate = now.AddDays(5)
                },
                new Bill
                {
                    UserId = user.Id,
                    Name = "المياه",
                    Amount = 95.00m,
                    IconName = "water_drop",
                    Color = "blue",
                    Category = "utilities",
                    IsPaid = false,
                    DueDate = now.AddDays(10)
                },
                new Bill
                {
                    UserId = user.Id,
                    Name = "الإنترنت",
                    Amount = 210.00m,
                    IconName = "wifi",
                    Color = "purple",
                    Category = "utilities",
                    IsPaid = false,
                    DueDate = now.AddDays(14)
                }
            };

            context.Bills.AddRange(bills);

            var transactions = new List<Transaction>
            {
                new Transaction
                {
                    UserId = user.Id,
                    AccountId = accounts[0].Id,
                    Title = "شراء من أمازون",
                    Amount = -120.00m,
                    IconName = "shopping_bag",
                    Color = "orange",
                    Date = now.AddDays(-1),
                    Type = "expense",
                    Category = "shopping",
                    Status = "Completed",
                    Reference = "TRX-1001"
                },
                new Transaction
                {
                    UserId = user.Id,
                    AccountId = accounts[0].Id,
                    Title = "راتب الشهر",
                    Amount = 3000.00m,
                    IconName = "work",
                    Color = "green",
                    Date = now.AddDays(-8),
                    Type = "income",
                    Category = "salary",
                    Status = "Completed",
                    Reference = "TRX-1002"
                },
                new Transaction
                {
                    UserId = user.Id,
                    AccountId = accounts[0].Id,
                    Title = "تحويل إلى فهد",
                    Amount = -450.00m,
                    IconName = "send_rounded",
                    Color = "green",
                    Date = now.AddDays(-10),
                    Type = "transfer",
                    Category = "transfer",
                    Status = "Completed",
                    Reference = "TRX-1003"
                },
                new Transaction
                {
                    UserId = user.Id,
                    AccountId = accounts[0].Id,
                    Title = "فاتورة الكهرباء",
                    Amount = -145.00m,
                    IconName = "receipt_long",
                    Color = "red",
                    Date = now.AddDays(-12),
                    Type = "expense",
                    Category = "utilities",
                    Status = "Completed",
                    Reference = "TRX-1004"
                }
            };

            context.Transactions.AddRange(transactions);

            var services = new List<Service>
            {
                new Service { Title = "تحويل محلي", Icon = "send_rounded", Color = "#0A7F5A", IsActive = true },
                new Service { Title = "تحويل دولي", Icon = "public", Color = "#1B8F6A", IsActive = true },
                new Service { Title = "سداد الفواتير", Icon = "receipt_long", Color = "#B79B5B", IsActive = true },
                new Service { Title = "شحن الجوال", Icon = "phone_android", Color = "#2B7CD3", IsActive = true },
                new Service { Title = "إدارة المستفيدين", Icon = "group_add", Color = "#546E7A", IsActive = true },
                new Service { Title = "المحافظ الرقمية", Icon = "account_balance_wallet", Color = "#7B1FA2", IsActive = true },
                new Service { Title = "الزكاة والتبرع", Icon = "volunteer_activism", Color = "#D84315", IsActive = true },
                new Service { Title = "الاستثمار", Icon = "trending_up", Color = "#388E3C", IsActive = true }
            };

            context.Services.AddRange(services);

            await context.SaveChangesAsync();
        }

        private static async Task SeedHeavyAsync(BankingDbContext context, SeedOptions options)
        {
            var random = new Random(42);
            var now = DateTime.UtcNow;
            var passwordHasher = new PasswordHasher();
            var originalDetectChanges = context.ChangeTracker.AutoDetectChangesEnabled;
            context.ChangeTracker.AutoDetectChangesEnabled = false;

            try
            {
                var firstNames = new[] { "محمد", "عمر", "سارة", "نور", "ليلى", "فهد", "عبدالله", "مريم", "علي", "ندى", "يوسف", "هند" };
                var lastNames = new[] { "الهاشمي", "العتيبي", "القحطاني", "الغامدي", "الحربي", "الأنصاري", "الزهري", "السبيعي" };
                var bankNames = new[] { "الراجحي", "ساب", "الأهلي", "الإنماء", "البلاد", "الرياض" };
                var colors = new[] { "#0A7F5A", "#1B8F6A", "#2B7CD3", "#546E7A", "#7B1FA2", "#D84315", "#B79B5B", "#22303E" };
                var categories = new[] { "shopping", "utilities", "salary", "transfer", "food", "travel", "medical", "education" };
                var icons = new[] { "shopping_bag", "receipt_long", "send_rounded", "public", "restaurant", "local_hospital", "school", "flight" };
                var billNames = new[] { "الكهرباء", "المياه", "الإنترنت", "الهاتف", "الايجار", "التأمين" };
                var serviceCatalog = new List<Service>
                {
                    new Service { Title = "تحويل محلي", Icon = "send_rounded", Color = "#0A7F5A", IsActive = true },
                    new Service { Title = "تحويل دولي", Icon = "public", Color = "#1B8F6A", IsActive = true },
                    new Service { Title = "سداد الفواتير", Icon = "receipt_long", Color = "#B79B5B", IsActive = true },
                    new Service { Title = "شحن الجوال", Icon = "phone_android", Color = "#2B7CD3", IsActive = true },
                    new Service { Title = "إدارة المستفيدين", Icon = "group_add", Color = "#546E7A", IsActive = true },
                    new Service { Title = "المحافظ الرقمية", Icon = "account_balance_wallet", Color = "#7B1FA2", IsActive = true },
                    new Service { Title = "الزكاة والتبرع", Icon = "volunteer_activism", Color = "#D84315", IsActive = true },
                    new Service { Title = "الاستثمار", Icon = "trending_up", Color = "#388E3C", IsActive = true }
                };

                var users = new List<User>(options.Users);
                for (var i = 1; i <= options.Users; i++)
                {
                    var name = $"{Pick(firstNames, random)} {Pick(lastNames, random)}";
                    var email = $"user{i}@example.com";
                    users.Add(new User
                    {
                        Name = name,
                        Email = email,
                        Phone = $"+2499{random.Next(10000000, 99999999)}",
                        CreatedAt = now.AddDays(-random.Next(10, 700)),
                        IsVip = random.NextDouble() < 0.15
                    });
                }

                context.Users.AddRange(users);
                await context.SaveChangesAsync();
                context.ChangeTracker.Clear();

                var credentials = new List<UserCredential>(users.Count);
                for (var i = 0; i < users.Count; i++)
                {
                    var password = GetPasswordForUser(i + 1);
                    var (hash, salt) = passwordHasher.HashPassword(password);
                    credentials.Add(new UserCredential
                    {
                        UserId = users[i].Id,
                        PasswordHash = hash,
                        PasswordSalt = salt,
                        CreatedAt = now
                    });
                }

                await SaveBatchAsync(context, credentials, options.BatchSize);

                var accounts = new List<Account>(options.Users * options.AccountsPerUser);
                for (var i = 0; i < users.Count; i++)
                {
                    for (var j = 0; j < options.AccountsPerUser; j++)
                    {
                        accounts.Add(new Account
                        {
                            UserId = users[i].Id,
                            Name = j == 0 ? "الحساب الجاري" : $"حساب فرعي {j + 1}",
                            Iban = BuildIban(random),
                            Balance = Math.Round((decimal)(random.NextDouble() * 50000), 2),
                            Currency = "SDG",
                            IsPrimary = j == 0,
                            CreatedAt = now.AddDays(-random.Next(10, 700))
                        });
                    }
                }

                await SaveBatchAsync(context, accounts, options.BatchSize);

                var accountsByUser = accounts
                    .GroupBy(a => a.UserId)
                    .ToDictionary(g => g.Key, g => g.ToList());

                var cards = new List<Card>(options.Users * options.CardsPerUser);
                foreach (var user in users)
                {
                    var userAccounts = accountsByUser[user.Id];
                    for (var j = 0; j < options.CardsPerUser; j++)
                    {
                        var account = userAccounts[random.Next(userAccounts.Count)];
                        var color = Pick(colors, random);
                        cards.Add(new Card
                        {
                            UserId = user.Id,
                            AccountId = account.Id,
                            CardNumber = BuildDigits(random, 16),
                            HolderName = user.Name,
                            ExpiryDate = new DateTime(now.Year + random.Next(1, 5), random.Next(1, 13), 1),
                            Type = random.NextDouble() < 0.5 ? "Debit" : "Credit",
                            ThemeStart = color,
                            ThemeEnd = Pick(colors, random),
                            IsActive = random.NextDouble() > 0.05
                        });
                    }
                }

                await SaveBatchAsync(context, cards, options.BatchSize);

                var beneficiaries = new List<Beneficiary>(options.Users * options.BeneficiariesPerUser);
                foreach (var user in users)
                {
                    for (var j = 0; j < options.BeneficiariesPerUser; j++)
                    {
                        beneficiaries.Add(new Beneficiary
                        {
                            UserId = user.Id,
                            Name = $"{Pick(firstNames, random)} {Pick(lastNames, random)}",
                            BankName = Pick(bankNames, random),
                            AccountNumber = BuildAccountNumber(random),
                            Color = Pick(colors, random),
                            CreatedAt = now.AddDays(-random.Next(10, 700))
                        });
                    }
                }

                await SaveBatchAsync(context, beneficiaries, options.BatchSize);

                var bills = new List<Bill>(options.Users * options.BillsPerUser);
                foreach (var user in users)
                {
                    for (var j = 0; j < options.BillsPerUser; j++)
                    {
                        var isPaid = random.NextDouble() < 0.65;
                        var dueDate = now.AddDays(random.Next(1, 30));
                        bills.Add(new Bill
                        {
                            UserId = user.Id,
                            Name = Pick(billNames, random),
                            Amount = Math.Round((decimal)(random.NextDouble() * 800 + 20), 2),
                            IconName = Pick(icons, random),
                            Color = Pick(colors, random),
                            Category = "utilities",
                            IsPaid = isPaid,
                            DueDate = dueDate,
                            PaidDate = isPaid ? dueDate.AddDays(-random.Next(1, 10)) : null
                        });
                    }
                }

                await SaveBatchAsync(context, bills, options.BatchSize);

                if (options.Services > 0)
                {
                    var services = new List<Service>();
                    while (services.Count < options.Services)
                    {
                        foreach (var service in serviceCatalog)
                        {
                            if (services.Count >= options.Services)
                            {
                                break;
                            }

                            services.Add(new Service
                            {
                                Title = service.Title,
                                Icon = service.Icon,
                                Color = service.Color,
                                IsActive = service.IsActive
                            });
                        }
                    }

                    await SaveBatchAsync(context, services, options.BatchSize);
                }

                var transactionBatch = new List<Transaction>(options.BatchSize);
                var transactionIndex = 0;
                foreach (var user in users)
                {
                    var userAccounts = accountsByUser[user.Id];
                    for (var j = 0; j < options.TransactionsPerUser; j++)
                    {
                        var amountRaw = Math.Round((decimal)(random.NextDouble() * 2000 + 5), 2);
                        var isIncome = random.NextDouble() < 0.3;
                        var amount = isIncome ? amountRaw : -amountRaw;
                        var category = Pick(categories, random);

                        transactionBatch.Add(new Transaction
                        {
                            UserId = user.Id,
                            AccountId = userAccounts[random.Next(userAccounts.Count)].Id,
                            Title = isIncome ? "دخل إضافي" : "عملية شراء",
                            Amount = amount,
                            IconName = Pick(icons, random),
                            Color = Pick(colors, random),
                            Date = now.AddDays(-random.Next(1, 365)),
                            Type = isIncome ? "income" : "expense",
                            Category = category,
                            Description = "عملية مولدة تلقائياً لغرض الاختبار",
                            Reference = $"TRX-{user.Id}-{transactionIndex++:D6}",
                            Status = random.NextDouble() < 0.9 ? "Completed" : "Pending"
                        });

                        if (transactionBatch.Count >= options.BatchSize)
                        {
                            await SaveBatchAsync(context, transactionBatch, options.BatchSize);
                        }
                    }
                }

                if (transactionBatch.Count > 0)
                {
                    await SaveBatchAsync(context, transactionBatch, options.BatchSize);
                }
            }
            finally
            {
                context.ChangeTracker.AutoDetectChangesEnabled = originalDetectChanges;
            }
        }

        private static async Task SaveBatchAsync<T>(BankingDbContext context, List<T> items, int batchSize) where T : class
        {
            if (items.Count == 0)
            {
                return;
            }

            if (items.Count <= batchSize)
            {
                context.AddRange(items);
                await context.SaveChangesAsync();
                context.ChangeTracker.Clear();
                items.Clear();
                return;
            }

            var offset = 0;
            while (offset < items.Count)
            {
                var count = Math.Min(batchSize, items.Count - offset);
                var batch = items.GetRange(offset, count);
                context.AddRange(batch);
                await context.SaveChangesAsync();
                context.ChangeTracker.Clear();
                offset += count;
            }

            items.Clear();
        }

        private static string Pick(string[] items, Random random)
        {
            return items[random.Next(items.Length)];
        }

        private static string BuildDigits(Random random, int length)
        {
            var digits = new char[length];
            for (var i = 0; i < length; i++)
            {
                digits[i] = (char)('0' + random.Next(0, 10));
            }

            return new string(digits);
        }

        private static string BuildIban(Random random)
        {
            return $"SA{random.Next(10, 99)}{BuildDigits(random, 20)}";
        }

        private static string BuildAccountNumber(Random random)
        {
            return $"SA{random.Next(10, 99)}{BuildDigits(random, 18)}";
        }

        private static string GetPasswordForUser(int index)
        {
            var pattern = Environment.GetEnvironmentVariable("SEED_PASSWORD_PATTERN");
            if (!string.IsNullOrWhiteSpace(pattern))
            {
                return pattern.Replace("{i}", index.ToString());
            }

            var fallback = Environment.GetEnvironmentVariable("SEED_PASSWORD");
            return string.IsNullOrWhiteSpace(fallback) ? "Pass@1234" : fallback;
        }

        private static bool GetBoolEnv(string name)
        {
            var value = Environment.GetEnvironmentVariable(name);
            return value != null && value.Equals("true", StringComparison.OrdinalIgnoreCase);
        }

        private static async Task ClearDataAsync(BankingDbContext context)
        {
            await context.Database.ExecuteSqlRawAsync("DELETE FROM [Transactions]");
            await context.Database.ExecuteSqlRawAsync("DELETE FROM [Cards]");
            await context.Database.ExecuteSqlRawAsync("DELETE FROM [Bills]");
            await context.Database.ExecuteSqlRawAsync("DELETE FROM [Beneficiaries]");
            await context.Database.ExecuteSqlRawAsync("DELETE FROM [Accounts]");
            await context.Database.ExecuteSqlRawAsync("DELETE FROM [Services]");
            await context.Database.ExecuteSqlRawAsync("DELETE FROM [UserCredentials]");
            await context.Database.ExecuteSqlRawAsync("DELETE FROM [Users]");
        }

        private sealed class SeedOptions
        {
            public int Users { get; init; }
            public int AccountsPerUser { get; init; }
            public int CardsPerUser { get; init; }
            public int BeneficiariesPerUser { get; init; }
            public int BillsPerUser { get; init; }
            public int TransactionsPerUser { get; init; }
            public int Services { get; init; }
            public int BatchSize { get; init; }

            public static SeedOptions FromEnvironment()
            {
                return new SeedOptions
                {
                    Users = GetIntEnv("SEED_USERS", 200, 1, 20000),
                    AccountsPerUser = GetIntEnv("SEED_ACCOUNTS_PER_USER", 3, 1, 20),
                    CardsPerUser = GetIntEnv("SEED_CARDS_PER_USER", 2, 0, 10),
                    BeneficiariesPerUser = GetIntEnv("SEED_BENEFICIARIES_PER_USER", 200, 0, 2000),
                    BillsPerUser = GetIntEnv("SEED_BILLS_PER_USER", 200, 0, 2000),
                    TransactionsPerUser = GetIntEnv("SEED_TRANSACTIONS_PER_USER", 10000, 0, 500000),
                    Services = GetIntEnv("SEED_SERVICES", 40, 0, 200),
                    BatchSize = GetIntEnv("SEED_BATCH_SIZE", 5000, 200, 20000)
                };
            }

            private static int GetIntEnv(string name, int defaultValue, int min, int max)
            {
                var raw = Environment.GetEnvironmentVariable(name);
                if (!int.TryParse(raw, out var value))
                {
                    value = defaultValue;
                }

                if (value < min) value = min;
                if (value > max) value = max;
                return value;
            }
        }
    }
}
