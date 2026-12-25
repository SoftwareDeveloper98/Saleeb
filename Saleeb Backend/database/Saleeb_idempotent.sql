IF OBJECT_ID(N'[__EFMigrationsHistory]') IS NULL
BEGIN
    CREATE TABLE [__EFMigrationsHistory] (
        [MigrationId] nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32) NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
END;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [AboutEntries] (
        [Id] uniqueidentifier NOT NULL,
        [Key] nvarchar(100) NOT NULL,
        [ValueAr] nvarchar(max) NOT NULL,
        [ValueEn] nvarchar(max) NOT NULL,
        [Order] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_AboutEntries] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [AuditLogs] (
        [Id] uniqueidentifier NOT NULL,
        [ActorId] uniqueidentifier NULL,
        [Action] nvarchar(100) NOT NULL,
        [Entity] nvarchar(100) NOT NULL,
        [EntityId] nvarchar(64) NULL,
        [Detail] nvarchar(max) NULL,
        [At] datetime2 NOT NULL,
        CONSTRAINT [PK_AuditLogs] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Churches] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(200) NOT NULL,
        [Code] nvarchar(40) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Churches] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [ContentReports] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [ReporterId] uniqueidentifier NOT NULL,
        [TargetType] nvarchar(16) NOT NULL,
        [TargetId] uniqueidentifier NOT NULL,
        [Reason] nvarchar(500) NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [HandledBy] uniqueidentifier NULL,
        [Resolution] nvarchar(max) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ContentReports] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [MediaAssets] (
        [Id] uniqueidentifier NOT NULL,
        [OwnerId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NULL,
        [FileName] nvarchar(260) NOT NULL,
        [StoredName] nvarchar(100) NOT NULL,
        [ContentType] nvarchar(100) NOT NULL,
        [Size] bigint NOT NULL,
        [Kind] nvarchar(10) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_MediaAssets] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Users] (
        [Id] uniqueidentifier NOT NULL,
        [Role] nvarchar(24) NOT NULL,
        [FullName] nvarchar(200) NOT NULL,
        [DisplayName] nvarchar(200) NULL,
        [Phone] nvarchar(32) NULL,
        [Email] nvarchar(256) NULL,
        [Username] nvarchar(64) NULL,
        [PasswordHash] nvarchar(512) NOT NULL,
        [MustChangePassword] bit NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [Avatar] nvarchar(500) NULL,
        [BirthDate] datetime2 NULL,
        [NationalId] nvarchar(32) NULL,
        [LegacyCode] nvarchar(40) NULL,
        [JoinedAt] datetime2 NOT NULL,
        [CredentialVersion] int NOT NULL,
        [FailedLogins] int NOT NULL,
        [LockedUntil] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Users] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_Users_Role] CHECK ([Role] IN ('admin','secretary','assistant_secretary','servant','student'))
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Families] (
        [Id] uniqueidentifier NOT NULL,
        [ChurchId] uniqueidentifier NULL,
        [Name] nvarchar(200) NOT NULL,
        [Tagline] nvarchar(300) NULL,
        [Description] nvarchar(max) NULL,
        [Logo] nvarchar(500) NULL,
        [Enabled] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Families] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Families_Churches_ChurchId] FOREIGN KEY ([ChurchId]) REFERENCES [Churches] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [CurrencyTransactions] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [Amount] int NOT NULL,
        [Type] nvarchar(16) NOT NULL,
        [RefId] uniqueidentifier NULL,
        [IssuerId] uniqueidentifier NULL,
        [Note] nvarchar(max) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_CurrencyTransactions] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_CurrencyTransactions_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [DeviceTokens] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Platform] nvarchar(10) NOT NULL,
        [Token] nvarchar(512) NOT NULL,
        [Enabled] bit NOT NULL,
        [LastSeenAt] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_DeviceTokens] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_DeviceTokens_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Notifications] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Title] nvarchar(200) NOT NULL,
        [Body] nvarchar(max) NOT NULL,
        [Type] nvarchar(32) NOT NULL,
        [Link] nvarchar(300) NULL,
        [ReadAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Notifications] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Notifications_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [PermissionGrants] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Key] nvarchar(100) NOT NULL,
        [Allow] bit NOT NULL,
        [FamilyId] uniqueidentifier NULL,
        [GrantedBy] uniqueidentifier NOT NULL,
        [ExpiresAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_PermissionGrants] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PermissionGrants_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [RefreshTokens] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [TokenHash] nvarchar(128) NOT NULL,
        [DeviceId] nvarchar(100) NULL,
        [ExpiresAt] datetime2 NOT NULL,
        [RevokedAt] datetime2 NULL,
        [ReplacedByTokenId] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_RefreshTokens] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RefreshTokens_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [StudentPublishGrants] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [Kind] nvarchar(16) NOT NULL,
        [GrantedBy] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_StudentPublishGrants] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_StudentPublishGrants_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Achievements] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [TitleAr] nvarchar(200) NOT NULL,
        [TitleEn] nvarchar(200) NOT NULL,
        [Icon] nvarchar(max) NULL,
        [PointsThreshold] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Achievements] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Achievements_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [AttendancePolicies] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [LateAfterMinutes] int NOT NULL,
        [PointsForPresent] int NOT NULL,
        [PointsForLate] int NOT NULL,
        [QrValiditySeconds] int NOT NULL,
        [AllowOtherClassStudents] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_AttendancePolicies] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_AttendancePolicies_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Events] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Title] nvarchar(200) NOT NULL,
        [Description] nvarchar(max) NULL,
        [Location] nvarchar(300) NULL,
        [Image] nvarchar(500) NULL,
        [StartsAt] datetime2 NOT NULL,
        [EndsAt] datetime2 NULL,
        [Capacity] int NULL,
        [Published] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Events] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Events_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [FamilyMembers] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [RoleInFamily] nvarchar(24) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_FamilyMembers] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_FamilyMembers_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_FamilyMembers_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [GamiCategories] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [NameAr] nvarchar(200) NOT NULL,
        [NameEn] nvarchar(200) NOT NULL,
        [Icon] nvarchar(max) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_GamiCategories] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_GamiCategories_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [HomeConfigs] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [SectionsJson] nvarchar(max) NOT NULL,
        [PublishedAt] datetime2 NULL,
        [ScheduledAt] datetime2 NULL,
        [PublishedBy] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_HomeConfigs] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_HomeConfigs_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [HomePublications] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [SectionsJson] nvarchar(max) NOT NULL,
        [PublishedBy] uniqueidentifier NOT NULL,
        [PublishedAt] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_HomePublications] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_HomePublications_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [PointsTransactions] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [Amount] int NOT NULL,
        [Reason] nvarchar(300) NOT NULL,
        [SourceType] nvarchar(24) NOT NULL,
        [SourceId] uniqueidentifier NULL,
        [IssuerId] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_PointsTransactions] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PointsTransactions_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_PointsTransactions_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Posts] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [AuthorId] uniqueidentifier NOT NULL,
        [Kind] nvarchar(16) NOT NULL,
        [Text] nvarchar(max) NULL,
        [MediaUrl] nvarchar(500) NULL,
        [Pinned] bit NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Posts] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Posts_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Posts_Users_AuthorId] FOREIGN KEY ([AuthorId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [ShopCategories] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [NameAr] nvarchar(200) NOT NULL,
        [NameEn] nvarchar(200) NOT NULL,
        [Order] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ShopCategories] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ShopCategories_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Stages] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Name] nvarchar(200) NOT NULL,
        [Order] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Stages] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Stages_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [StudentAchievements] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [AchievementId] uniqueidentifier NOT NULL,
        [EarnedAt] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_StudentAchievements] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_StudentAchievements_Achievements_AchievementId] FOREIGN KEY ([AchievementId]) REFERENCES [Achievements] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_StudentAchievements_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [EventRegistrations] (
        [Id] uniqueidentifier NOT NULL,
        [EventId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_EventRegistrations] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_EventRegistrations_Events_EventId] FOREIGN KEY ([EventId]) REFERENCES [Events] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_EventRegistrations_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [PostComments] (
        [Id] uniqueidentifier NOT NULL,
        [PostId] uniqueidentifier NOT NULL,
        [AuthorId] uniqueidentifier NOT NULL,
        [ParentId] uniqueidentifier NULL,
        [Text] nvarchar(2000) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_PostComments] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PostComments_Posts_PostId] FOREIGN KEY ([PostId]) REFERENCES [Posts] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_PostComments_Users_AuthorId] FOREIGN KEY ([AuthorId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [PostReactions] (
        [Id] uniqueidentifier NOT NULL,
        [PostId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Reaction] nvarchar(24) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_PostReactions] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PostReactions_Posts_PostId] FOREIGN KEY ([PostId]) REFERENCES [Posts] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_PostReactions_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [ShopProducts] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [CategoryId] uniqueidentifier NULL,
        [NameAr] nvarchar(200) NOT NULL,
        [NameEn] nvarchar(200) NOT NULL,
        [Description] nvarchar(max) NULL,
        [Image] nvarchar(500) NULL,
        [Price] int NOT NULL,
        [Stock] int NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ShopProducts] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_ShopProducts_Price] CHECK ([Price] >= 0),
        CONSTRAINT [CK_ShopProducts_Stock] CHECK ([Stock] >= 0),
        CONSTRAINT [FK_ShopProducts_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ShopProducts_ShopCategories_CategoryId] FOREIGN KEY ([CategoryId]) REFERENCES [ShopCategories] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Groups] (
        [Id] uniqueidentifier NOT NULL,
        [StageId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Name] nvarchar(200) NOT NULL,
        [Order] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Groups] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Groups_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Groups_Stages_StageId] FOREIGN KEY ([StageId]) REFERENCES [Stages] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [ShopOffers] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [ProductId] uniqueidentifier NOT NULL,
        [DiscountPercent] int NOT NULL,
        [StartsAt] datetime2 NOT NULL,
        [EndsAt] datetime2 NOT NULL,
        [Published] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ShopOffers] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_ShopOffers_Discount] CHECK ([DiscountPercent] BETWEEN 1 AND 100),
        CONSTRAINT [FK_ShopOffers_ShopProducts_ProductId] FOREIGN KEY ([ProductId]) REFERENCES [ShopProducts] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [ShopOrders] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [ProductId] uniqueidentifier NOT NULL,
        [Qty] int NOT NULL,
        [UnitPrice] int NOT NULL,
        [Total] int NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [IdempotencyKey] nvarchar(64) NOT NULL,
        [Note] nvarchar(max) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ShopOrders] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ShopOrders_ShopProducts_ProductId] FOREIGN KEY ([ProductId]) REFERENCES [ShopProducts] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ShopOrders_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [AttendanceSessions] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [GroupId] uniqueidentifier NOT NULL,
        [Title] nvarchar(200) NOT NULL,
        [ScheduledAt] datetime2 NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_AttendanceSessions] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_AttendanceSessions_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_AttendanceSessions_Groups_GroupId] FOREIGN KEY ([GroupId]) REFERENCES [Groups] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Competitions] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [GroupId] uniqueidentifier NULL,
        [Scope] nvarchar(16) NOT NULL,
        [Title] nvarchar(200) NOT NULL,
        [Description] nvarchar(max) NULL,
        [StartsAt] datetime2 NOT NULL,
        [EndsAt] datetime2 NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [WinnerPoints] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Competitions] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_Competitions_Scope] CHECK ([Scope] IN ('family','group')),
        CONSTRAINT [FK_Competitions_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Competitions_Groups_GroupId] FOREIGN KEY ([GroupId]) REFERENCES [Groups] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [GroupAssignments] (
        [Id] uniqueidentifier NOT NULL,
        [GroupId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [AssignmentRole] nvarchar(24) NOT NULL,
        [IsLeader] bit NOT NULL,
        [From] datetime2 NOT NULL,
        [To] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_GroupAssignments] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_GroupAssignments_Groups_GroupId] FOREIGN KEY ([GroupId]) REFERENCES [Groups] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_GroupAssignments_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [AttendanceRecords] (
        [Id] uniqueidentifier NOT NULL,
        [SessionId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [Method] nvarchar(16) NOT NULL,
        [RecordedBy] uniqueidentifier NULL,
        [RecordedAt] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_AttendanceRecords] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_AttendanceRecords_AttendanceSessions_SessionId] FOREIGN KEY ([SessionId]) REFERENCES [AttendanceSessions] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_AttendanceRecords_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [Challenges] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [GroupId] uniqueidentifier NULL,
        [CategoryId] uniqueidentifier NULL,
        [CompetitionId] uniqueidentifier NULL,
        [Title] nvarchar(200) NOT NULL,
        [Description] nvarchar(max) NULL,
        [Points] int NOT NULL,
        [StartsAt] datetime2 NOT NULL,
        [EndsAt] datetime2 NOT NULL,
        [RequiresReview] bit NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Challenges] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Challenges_Competitions_CompetitionId] FOREIGN KEY ([CompetitionId]) REFERENCES [Competitions] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Challenges_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Challenges_GamiCategories_CategoryId] FOREIGN KEY ([CategoryId]) REFERENCES [GamiCategories] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Challenges_Groups_GroupId] FOREIGN KEY ([GroupId]) REFERENCES [Groups] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE TABLE [ChallengeSubmissions] (
        [Id] uniqueidentifier NOT NULL,
        [ChallengeId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [Text] nvarchar(max) NULL,
        [MediaUrl] nvarchar(500) NULL,
        [Status] nvarchar(16) NOT NULL,
        [ReviewedBy] uniqueidentifier NULL,
        [ReviewNote] nvarchar(max) NULL,
        [ReviewedAt] datetime2 NULL,
        [AwardTxId] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ChallengeSubmissions] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ChallengeSubmissions_Challenges_ChallengeId] FOREIGN KEY ([ChallengeId]) REFERENCES [Challenges] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ChallengeSubmissions_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_AboutEntries_Key] ON [AboutEntries] ([Key]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Achievements_FamilyId] ON [Achievements] ([FamilyId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_AttendancePolicies_FamilyId] ON [AttendancePolicies] ([FamilyId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_AttendanceRecords_SessionId_StudentId] ON [AttendanceRecords] ([SessionId], [StudentId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_AttendanceRecords_StudentId] ON [AttendanceRecords] ([StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_AttendanceSessions_FamilyId_ScheduledAt] ON [AttendanceSessions] ([FamilyId], [ScheduledAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_AttendanceSessions_GroupId] ON [AttendanceSessions] ([GroupId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_AuditLogs_At] ON [AuditLogs] ([At]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_AuditLogs_Entity_EntityId] ON [AuditLogs] ([Entity], [EntityId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ChallengeSubmissions_ChallengeId_StudentId] ON [ChallengeSubmissions] ([ChallengeId], [StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ChallengeSubmissions_FamilyId_Status] ON [ChallengeSubmissions] ([FamilyId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ChallengeSubmissions_StudentId] ON [ChallengeSubmissions] ([StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Challenges_CategoryId] ON [Challenges] ([CategoryId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Challenges_CompetitionId] ON [Challenges] ([CompetitionId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Challenges_FamilyId_Status] ON [Challenges] ([FamilyId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Challenges_GroupId] ON [Challenges] ([GroupId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Competitions_FamilyId_Status] ON [Competitions] ([FamilyId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Competitions_GroupId] ON [Competitions] ([GroupId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ContentReports_FamilyId_Status] ON [ContentReports] ([FamilyId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_CurrencyTransactions_FamilyId_StudentId_CreatedAt] ON [CurrencyTransactions] ([FamilyId], [StudentId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_CurrencyTransactions_StudentId] ON [CurrencyTransactions] ([StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_DeviceTokens_Token] ON [DeviceTokens] ([Token]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_DeviceTokens_UserId] ON [DeviceTokens] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_EventRegistrations_EventId_UserId] ON [EventRegistrations] ([EventId], [UserId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_EventRegistrations_UserId] ON [EventRegistrations] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Events_FamilyId_StartsAt] ON [Events] ([FamilyId], [StartsAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Families_ChurchId] ON [Families] ([ChurchId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Families_Name] ON [Families] ([Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_FamilyMembers_FamilyId_UserId] ON [FamilyMembers] ([FamilyId], [UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_FamilyMembers_UserId] ON [FamilyMembers] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_GamiCategories_FamilyId] ON [GamiCategories] ([FamilyId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_GroupAssignments_GroupId_UserId] ON [GroupAssignments] ([GroupId], [UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_GroupAssignments_UserId] ON [GroupAssignments] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Groups_FamilyId_StageId] ON [Groups] ([FamilyId], [StageId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Groups_StageId] ON [Groups] ([StageId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_HomeConfigs_FamilyId_Status] ON [HomeConfigs] ([FamilyId], [Status]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_HomePublications_FamilyId_PublishedAt] ON [HomePublications] ([FamilyId], [PublishedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_MediaAssets_OwnerId] ON [MediaAssets] ([OwnerId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Notifications_UserId_CreatedAt] ON [Notifications] ([UserId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PermissionGrants_UserId_Key] ON [PermissionGrants] ([UserId], [Key]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PointsTransactions_FamilyId_StudentId_CreatedAt] ON [PointsTransactions] ([FamilyId], [StudentId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PointsTransactions_SourceType_SourceId] ON [PointsTransactions] ([SourceType], [SourceId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PointsTransactions_StudentId] ON [PointsTransactions] ([StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PostComments_AuthorId] ON [PostComments] ([AuthorId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PostComments_PostId_CreatedAt] ON [PostComments] ([PostId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_PostReactions_PostId_UserId] ON [PostReactions] ([PostId], [UserId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_PostReactions_UserId] ON [PostReactions] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Posts_AuthorId] ON [Posts] ([AuthorId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Posts_FamilyId_Status_CreatedAt] ON [Posts] ([FamilyId], [Status], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_RefreshTokens_TokenHash] ON [RefreshTokens] ([TokenHash]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_RefreshTokens_UserId] ON [RefreshTokens] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ShopCategories_FamilyId] ON [ShopCategories] ([FamilyId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ShopOffers_FamilyId_StartsAt_EndsAt] ON [ShopOffers] ([FamilyId], [StartsAt], [EndsAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ShopOffers_ProductId] ON [ShopOffers] ([ProductId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ShopOrders_FamilyId_Status_CreatedAt] ON [ShopOrders] ([FamilyId], [Status], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ShopOrders_ProductId] ON [ShopOrders] ([ProductId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_ShopOrders_StudentId_IdempotencyKey] ON [ShopOrders] ([StudentId], [IdempotencyKey]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ShopProducts_CategoryId] ON [ShopProducts] ([CategoryId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_ShopProducts_FamilyId_Status] ON [ShopProducts] ([FamilyId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Stages_FamilyId_Order] ON [Stages] ([FamilyId], [Order]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_StudentAchievements_AchievementId] ON [StudentAchievements] ([AchievementId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentAchievements_StudentId_AchievementId] ON [StudentAchievements] ([StudentId], [AchievementId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_StudentPublishGrants_FamilyId_StudentId_Kind] ON [StudentPublishGrants] ([FamilyId], [StudentId], [Kind]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_StudentPublishGrants_StudentId] ON [StudentPublishGrants] ([StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Users_Email] ON [Users] ([Email]) WHERE [Email] IS NOT NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Users_LegacyCode] ON [Users] ([LegacyCode]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Users_Phone] ON [Users] ([Phone]) WHERE [Phone] IS NOT NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Users_Role_Status] ON [Users] ([Role], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Users_Username] ON [Users] ([Username]) WHERE [Username] IS NOT NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214103937_InitialCreate'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261214103937_InitialCreate', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215200048_AddShopProductRowVersion'
)
BEGIN
    ALTER TABLE [ShopProducts] ADD [RowVersion] rowversion NOT NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215200048_AddShopProductRowVersion'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261215200048_AddShopProductRowVersion', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    ALTER TABLE [Users] ADD [Bio] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    ALTER TABLE [Users] ADD [ConfessionChurch] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    ALTER TABLE [Users] ADD [ConfessionFather] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    ALTER TABLE [Users] ADD [TalentsJson] nvarchar(2000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    CREATE TABLE [Friendships] (
        [Id] uniqueidentifier NOT NULL,
        [RequesterId] uniqueidentifier NOT NULL,
        [ReceiverId] uniqueidentifier NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Friendships] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Friendships_Users_ReceiverId] FOREIGN KEY ([ReceiverId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Friendships_Users_RequesterId] FOREIGN KEY ([RequesterId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    CREATE TABLE [ProfileLayouts] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Status] nvarchar(16) NOT NULL,
        [Json] nvarchar(max) NOT NULL,
        [PublishedAt] datetime2 NULL,
        [PublishedBy] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ProfileLayouts] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ProfileLayouts_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    CREATE INDEX [IX_Friendships_ReceiverId_Status] ON [Friendships] ([ReceiverId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    CREATE INDEX [IX_Friendships_RequesterId_ReceiverId] ON [Friendships] ([RequesterId], [ReceiverId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ProfileLayouts_FamilyId_Status] ON [ProfileLayouts] ([FamilyId], [Status]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216091849_AddSocialProfile'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216091849_AddSocialProfile', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216093447_AboutTitles'
)
BEGIN
    ALTER TABLE [AboutEntries] ADD [TitleAr] nvarchar(max) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216093447_AboutTitles'
)
BEGIN
    ALTER TABLE [AboutEntries] ADD [TitleEn] nvarchar(max) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216093447_AboutTitles'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216093447_AboutTitles', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE TABLE [Conversations] (
        [Id] uniqueidentifier NOT NULL,
        [Type] nvarchar(10) NOT NULL,
        [Title] nvarchar(200) NULL,
        [LastMessageAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Conversations] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE TABLE [ChatMessages] (
        [Id] uniqueidentifier NOT NULL,
        [ConversationId] uniqueidentifier NOT NULL,
        [SenderId] uniqueidentifier NOT NULL,
        [Text] nvarchar(2000) NOT NULL,
        [MediaUrl] nvarchar(500) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ChatMessages] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ChatMessages_Conversations_ConversationId] FOREIGN KEY ([ConversationId]) REFERENCES [Conversations] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ChatMessages_Users_SenderId] FOREIGN KEY ([SenderId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE TABLE [ConversationMembers] (
        [Id] uniqueidentifier NOT NULL,
        [ConversationId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [LastReadAt] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ConversationMembers] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ConversationMembers_Conversations_ConversationId] FOREIGN KEY ([ConversationId]) REFERENCES [Conversations] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ConversationMembers_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE TABLE [ChatReactions] (
        [Id] uniqueidentifier NOT NULL,
        [MessageId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Emoji] nvarchar(16) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ChatReactions] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ChatReactions_ChatMessages_MessageId] FOREIGN KEY ([MessageId]) REFERENCES [ChatMessages] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ChatReactions_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE INDEX [IX_ChatMessages_ConversationId_CreatedAt] ON [ChatMessages] ([ConversationId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE INDEX [IX_ChatMessages_SenderId] ON [ChatMessages] ([SenderId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ChatReactions_MessageId_UserId] ON [ChatReactions] ([MessageId], [UserId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE INDEX [IX_ChatReactions_UserId] ON [ChatReactions] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ConversationMembers_ConversationId_UserId] ON [ConversationMembers] ([ConversationId], [UserId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE INDEX [IX_ConversationMembers_UserId] ON [ConversationMembers] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    CREATE INDEX [IX_Conversations_LastMessageAt] ON [Conversations] ([LastMessageAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216100051_ChatModule'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216100051_ChatModule', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE TABLE [AppSettings] (
        [Id] uniqueidentifier NOT NULL,
        [Key] nvarchar(100) NOT NULL,
        [Json] nvarchar(max) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_AppSettings] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE TABLE [FamilyWheelCfgs] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Json] nvarchar(max) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_FamilyWheelCfgs] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_FamilyWheelCfgs_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE TABLE [LuckyWheels] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Json] nvarchar(max) NOT NULL,
        [Published] bit NOT NULL,
        [Archived] bit NOT NULL,
        [Version] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_LuckyWheels] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LuckyWheels_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE TABLE [PrizeRedemptions] (
        [Id] uniqueidentifier NOT NULL,
        [SpinId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [WheelId] uniqueidentifier NOT NULL,
        [PrizeId] nvarchar(64) NOT NULL,
        [PrizeNameAr] nvarchar(200) NOT NULL,
        [PrizeNameEn] nvarchar(200) NOT NULL,
        [Status] nvarchar(10) NOT NULL,
        [StatusBy] uniqueidentifier NULL,
        [StatusAt] datetime2 NULL,
        [Note] nvarchar(500) NOT NULL,
        [ExpiresAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_PrizeRedemptions] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE TABLE [WheelAudits] (
        [Id] uniqueidentifier NOT NULL,
        [ActorId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Action] nvarchar(60) NOT NULL,
        [Target] nvarchar(100) NOT NULL,
        [Detail] nvarchar(500) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_WheelAudits] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE TABLE [WheelExtraSpins] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [WheelId] uniqueidentifier NOT NULL,
        [IdemKey] nvarchar(100) NOT NULL,
        [Points] int NOT NULL,
        [Status] nvarchar(10) NOT NULL,
        [UsedBySpinId] uniqueidentifier NULL,
        [At] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_WheelExtraSpins] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_WheelExtraSpins_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE TABLE [WheelSpins] (
        [Id] uniqueidentifier NOT NULL,
        [WheelId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [GradeId] uniqueidentifier NULL,
        [PrizeId] nvarchar(64) NOT NULL,
        [PrizeNameAr] nvarchar(200) NOT NULL,
        [PrizeNameEn] nvarchar(200) NOT NULL,
        [Category] nvarchar(24) NOT NULL,
        [Value] int NOT NULL,
        [At] datetime2 NOT NULL,
        [Collected] bit NOT NULL,
        [IdemKey] nvarchar(100) NULL,
        [SpinType] nvarchar(10) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_WheelSpins] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_WheelSpins_LuckyWheels_WheelId] FOREIGN KEY ([WheelId]) REFERENCES [LuckyWheels] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_WheelSpins_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_AppSettings_Key] ON [AppSettings] ([Key]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_FamilyWheelCfgs_FamilyId] ON [FamilyWheelCfgs] ([FamilyId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE INDEX [IX_LuckyWheels_FamilyId_Published] ON [LuckyWheels] ([FamilyId], [Published]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE INDEX [IX_PrizeRedemptions_FamilyId_Status] ON [PrizeRedemptions] ([FamilyId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE INDEX [IX_PrizeRedemptions_SpinId] ON [PrizeRedemptions] ([SpinId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE INDEX [IX_WheelAudits_FamilyId_CreatedAt] ON [WheelAudits] ([FamilyId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_WheelExtraSpins_UserId_IdemKey] ON [WheelExtraSpins] ([UserId], [IdemKey]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE INDEX [IX_WheelExtraSpins_UserId_WheelId_Status] ON [WheelExtraSpins] ([UserId], [WheelId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE INDEX [IX_WheelSpins_FamilyId_At] ON [WheelSpins] ([FamilyId], [At]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_WheelSpins_UserId_IdemKey] ON [WheelSpins] ([UserId], [IdemKey]) WHERE [IsDeleted] = 0 AND [IdemKey] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    CREATE INDEX [IX_WheelSpins_WheelId_UserId_At] ON [WheelSpins] ([WheelId], [UserId], [At]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216102742_WheelModule'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216102742_WheelModule', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216103436_ContentModule'
)
BEGIN
    CREATE TABLE [ContentAudits] (
        [Id] uniqueidentifier NOT NULL,
        [Kind] nvarchar(30) NOT NULL,
        [ContentId] nvarchar(64) NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [ActorId] uniqueidentifier NOT NULL,
        [Action] nvarchar(60) NOT NULL,
        [From] nvarchar(20) NULL,
        [To] nvarchar(20) NULL,
        [Detail] nvarchar(500) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ContentAudits] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216103436_ContentModule'
)
BEGIN
    CREATE TABLE [ContentItems] (
        [Id] uniqueidentifier NOT NULL,
        [Kind] nvarchar(30) NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Json] nvarchar(max) NOT NULL,
        [Status] nvarchar(20) NOT NULL,
        [Step] int NOT NULL,
        [SubmittedBy] uniqueidentifier NULL,
        [NotesJson] nvarchar(max) NOT NULL,
        [StartsAt] datetime2 NULL,
        [EndsAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ContentItems] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ContentItems_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216103436_ContentModule'
)
BEGIN
    CREATE TABLE [ContentSettings] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Key] nvarchar(60) NOT NULL,
        [Json] nvarchar(max) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ContentSettings] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ContentSettings_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216103436_ContentModule'
)
BEGIN
    CREATE INDEX [IX_ContentAudits_FamilyId_Kind_CreatedAt] ON [ContentAudits] ([FamilyId], [Kind], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216103436_ContentModule'
)
BEGIN
    CREATE INDEX [IX_ContentItems_FamilyId_Kind_Status] ON [ContentItems] ([FamilyId], [Kind], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216103436_ContentModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ContentSettings_FamilyId_Key] ON [ContentSettings] ([FamilyId], [Key]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216103436_ContentModule'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216103436_ContentModule', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104201_ToursModule'
)
BEGIN
    CREATE TABLE [TourProgress] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [CampaignId] nvarchar(100) NOT NULL,
        [ShownCount] int NOT NULL,
        [LastShownAt] datetime2 NULL,
        [CompletedAt] datetime2 NULL,
        [SkippedAt] datetime2 NULL,
        [Revision] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_TourProgress] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_TourProgress_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_TourProgress_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104201_ToursModule'
)
BEGIN
    CREATE INDEX [IX_TourProgress_FamilyId_CampaignId] ON [TourProgress] ([FamilyId], [CampaignId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104201_ToursModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_TourProgress_UserId_FamilyId_CampaignId] ON [TourProgress] ([UserId], [FamilyId], [CampaignId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104201_ToursModule'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216104201_ToursModule', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    ALTER TABLE [WheelSpins] ADD [CampaignId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    ALTER TABLE [WheelExtraSpins] ADD [CampaignId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    ALTER TABLE [PrizeRedemptions] ADD [CampaignId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    ALTER TABLE [ContentItems] ADD [Version] int NOT NULL DEFAULT 0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    CREATE TABLE [HotEvents] (
        [Id] uniqueidentifier NOT NULL,
        [CampaignId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Event] nvarchar(20) NOT NULL,
        [At] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_HotEvents] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    CREATE TABLE [HotSent] (
        [Id] uniqueidentifier NOT NULL,
        [CampaignId] uniqueidentifier NOT NULL,
        [Key] nvarchar(160) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_HotSent] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    CREATE INDEX [IX_HotEvents_CampaignId_Event] ON [HotEvents] ([CampaignId], [Event]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_HotSent_CampaignId_Key] ON [HotSent] ([CampaignId], [Key]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216104842_HotModule'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216104842_HotModule', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216105100_WheelRecordsPolymorphicKey'
)
BEGIN
    ALTER TABLE [WheelSpins] DROP CONSTRAINT [FK_WheelSpins_LuckyWheels_WheelId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216105100_WheelRecordsPolymorphicKey'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216105100_WheelRecordsPolymorphicKey', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110343_PasswordResets'
)
BEGIN
    CREATE TABLE [PasswordResetEvents] (
        [Id] uniqueidentifier NOT NULL,
        [RequestId] uniqueidentifier NOT NULL,
        [ActorId] uniqueidentifier NULL,
        [Action] nvarchar(24) NOT NULL,
        [Detail] nvarchar(1000) NULL,
        [At] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_PasswordResetEvents] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110343_PasswordResets'
)
BEGIN
    CREATE TABLE [PasswordResetRequests] (
        [Id] uniqueidentifier NOT NULL,
        [TargetUserId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NULL,
        [Status] nvarchar(12) NOT NULL,
        [IdentifierType] nvarchar(12) NOT NULL,
        [ExpiresAt] datetime2 NOT NULL,
        [ProcessedBy] uniqueidentifier NULL,
        [ProcessedAt] datetime2 NULL,
        [Resolution] nvarchar(24) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_PasswordResetRequests] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110343_PasswordResets'
)
BEGIN
    CREATE INDEX [IX_PasswordResetEvents_RequestId] ON [PasswordResetEvents] ([RequestId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110343_PasswordResets'
)
BEGIN
    CREATE INDEX [IX_PasswordResetRequests_FamilyId_Status] ON [PasswordResetRequests] ([FamilyId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110343_PasswordResets'
)
BEGIN
    CREATE INDEX [IX_PasswordResetRequests_TargetUserId_Status] ON [PasswordResetRequests] ([TargetUserId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110343_PasswordResets'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216110343_PasswordResets', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110532_AccountGuardian'
)
BEGIN
    ALTER TABLE [Users] ADD [GuardianName] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110532_AccountGuardian'
)
BEGIN
    ALTER TABLE [Users] ADD [GuardianPhone] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110532_AccountGuardian'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216110532_AccountGuardian', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110642_ProfileExtras'
)
BEGIN
    ALTER TABLE [Users] ADD [FatherPhone] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110642_ProfileExtras'
)
BEGIN
    ALTER TABLE [Users] ADD [IsDeacon] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110642_ProfileExtras'
)
BEGIN
    ALTER TABLE [Users] ADD [MotherPhone] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216110642_ProfileExtras'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216110642_ProfileExtras', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] DROP CONSTRAINT [CK_ShopOffers_Discount];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOrders] ADD [OfferId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    DECLARE @var nvarchar(max);
    SELECT @var = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[ShopOffers]') AND [c].[name] = N'ProductId');
    IF @var IS NOT NULL EXEC(N'ALTER TABLE [ShopOffers] DROP CONSTRAINT ' + @var + ';');
    ALTER TABLE [ShopOffers] ALTER COLUMN [ProductId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [CategoryId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [DescAr] nvarchar(1000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [DescEn] nvarchar(1000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [DiscountedPrice] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [GradeIdsJson] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [Image] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [Limit] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [MaxPerUser] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [ShowOnDashboard] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [Sold] int NOT NULL DEFAULT 0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [Stored] nvarchar(12) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [TitleAr] nvarchar(200) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    ALTER TABLE [ShopOffers] ADD [TitleEn] nvarchar(200) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    CREATE INDEX [IX_ShopOffers_FamilyId_CategoryId] ON [ShopOffers] ([FamilyId], [CategoryId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    EXEC(N'ALTER TABLE [ShopOffers] ADD CONSTRAINT [CK_ShopOffers_Discount] CHECK ([DiscountPercent] BETWEEN 0 AND 100)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    EXEC(N'UPDATE [ShopOffers] SET [Stored] = CASE WHEN [Published] = 1 THEN ''active'' ELSE ''draft'' END WHERE LEN([Stored]) = 0')
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216111806_ShopOffersRich'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216111806_ShopOffersRich', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    ALTER TABLE [StudentPublishGrants] ADD [Allowed] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    EXEC(N'UPDATE [StudentPublishGrants] SET [Allowed] = 1')
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    ALTER TABLE [PostComments] ADD [PredefinedId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    ALTER TABLE [PostComments] ADD [TextAr] nvarchar(400) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    ALTER TABLE [PostComments] ADD [TextEn] nvarchar(400) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    CREATE TABLE [CommentCategories] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [NameAr] nvarchar(80) NOT NULL,
        [NameEn] nvarchar(80) NOT NULL,
        [Emoji] nvarchar(16) NOT NULL,
        [DisplayOrder] int NOT NULL,
        [IsActive] bit NOT NULL,
        [Scope] nvarchar(12) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_CommentCategories] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    CREATE TABLE [ContentSaves] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Kind] nvarchar(12) NOT NULL,
        [ContentId] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ContentSaves] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ContentSaves_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    CREATE TABLE [CommentTemplates] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [CategoryId] uniqueidentifier NOT NULL,
        [TextAr] nvarchar(320) NOT NULL,
        [TextEn] nvarchar(320) NOT NULL,
        [Emoji] nvarchar(16) NOT NULL,
        [DisplayOrder] int NOT NULL,
        [IsActive] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_CommentTemplates] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_CommentTemplates_CommentCategories_CategoryId] FOREIGN KEY ([CategoryId]) REFERENCES [CommentCategories] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    CREATE INDEX [IX_CommentCategories_FamilyId_DisplayOrder] ON [CommentCategories] ([FamilyId], [DisplayOrder]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    CREATE INDEX [IX_CommentTemplates_CategoryId] ON [CommentTemplates] ([CategoryId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    CREATE INDEX [IX_CommentTemplates_FamilyId_CategoryId_DisplayOrder] ON [CommentTemplates] ([FamilyId], [CategoryId], [DisplayOrder]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    CREATE INDEX [IX_ContentSaves_UserId_CreatedAt] ON [ContentSaves] ([UserId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ContentSaves_UserId_Kind_ContentId] ON [ContentSaves] ([UserId], [Kind], [ContentId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216144745_InteractionModule'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216144745_InteractionModule', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    ALTER TABLE [ContentReports] ADD [MediaUrl] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    ALTER TABLE [ContentReports] ADD [OwnerId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    ALTER TABLE [ContentReports] ADD [ReviewedAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    ALTER TABLE [ContentReports] ADD [Warned] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    CREATE TABLE [CommentLikes] (
        [Id] uniqueidentifier NOT NULL,
        [CommentId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_CommentLikes] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_CommentLikes_PostComments_CommentId] FOREIGN KEY ([CommentId]) REFERENCES [PostComments] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CommentLikes_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    CREATE TABLE [UserBlocks] (
        [Id] uniqueidentifier NOT NULL,
        [BlockerId] uniqueidentifier NOT NULL,
        [BlockedId] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_UserBlocks] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_UserBlocks_Users_BlockedId] FOREIGN KEY ([BlockedId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_UserBlocks_Users_BlockerId] FOREIGN KEY ([BlockerId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_CommentLikes_CommentId_UserId] ON [CommentLikes] ([CommentId], [UserId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    CREATE INDEX [IX_CommentLikes_UserId] ON [CommentLikes] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    CREATE INDEX [IX_UserBlocks_BlockedId] ON [UserBlocks] ([BlockedId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_UserBlocks_BlockerId_BlockedId] ON [UserBlocks] ([BlockerId], [BlockedId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216145534_ModerationExtras'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216145534_ModerationExtras', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216150006_OrgStatusLinks'
)
BEGIN
    ALTER TABLE [Stages] ADD [Status] nvarchar(20) NOT NULL DEFAULT N'active';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216150006_OrgStatusLinks'
)
BEGIN
    ALTER TABLE [Groups] ADD [Status] nvarchar(20) NOT NULL DEFAULT N'active';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216150006_OrgStatusLinks'
)
BEGIN
    ALTER TABLE [GroupAssignments] ADD [ServantId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216150006_OrgStatusLinks'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216150006_OrgStatusLinks', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216150713_EventsAdmin'
)
BEGIN
    ALTER TABLE [Events] ADD [Archived] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216150713_EventsAdmin'
)
BEGIN
    ALTER TABLE [EventRegistrations] ADD [Attended] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216150713_EventsAdmin'
)
BEGIN
    ALTER TABLE [EventRegistrations] ADD [AttendedAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216150713_EventsAdmin'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216150713_EventsAdmin', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    ALTER TABLE [Competitions] ADD [ResultsPublishedAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    CREATE TABLE [CompetitionEntries] (
        [Id] uniqueidentifier NOT NULL,
        [CompetitionId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_CompetitionEntries] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_CompetitionEntries_Competitions_CompetitionId] FOREIGN KEY ([CompetitionId]) REFERENCES [Competitions] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CompetitionEntries_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    CREATE TABLE [GamiExtras] (
        [Id] uniqueidentifier NOT NULL,
        [Kind] nvarchar(20) NOT NULL,
        [TargetId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [Json] nvarchar(max) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_GamiExtras] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    CREATE TABLE [GamiTargets] (
        [Id] uniqueidentifier NOT NULL,
        [Kind] nvarchar(20) NOT NULL,
        [TargetId] uniqueidentifier NOT NULL,
        [GroupId] uniqueidentifier NULL,
        [StudentId] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_GamiTargets] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_CompetitionEntries_CompetitionId_StudentId] ON [CompetitionEntries] ([CompetitionId], [StudentId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    CREATE INDEX [IX_CompetitionEntries_StudentId] ON [CompetitionEntries] ([StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_GamiExtras_TargetId] ON [GamiExtras] ([TargetId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    CREATE INDEX [IX_GamiTargets_TargetId_GroupId] ON [GamiTargets] ([TargetId], [GroupId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    CREATE INDEX [IX_GamiTargets_TargetId_StudentId] ON [GamiTargets] ([TargetId], [StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216153253_GamificationExtras'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216153253_GamificationExtras', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216154135_ReelsShares'
)
BEGIN
    CREATE TABLE [ContentShares] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Kind] nvarchar(20) NOT NULL,
        [ContentId] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ContentShares] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216154135_ReelsShares'
)
BEGIN
    CREATE INDEX [IX_ContentShares_Kind_ContentId] ON [ContentShares] ([Kind], [ContentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261216154135_ReelsShares'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261216154135_ReelsShares', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [BibleBooks] (
        [Id] uniqueidentifier NOT NULL,
        [Edition] nvarchar(64) NOT NULL,
        [Code] nvarchar(16) NOT NULL,
        [Name] nvarchar(120) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_BibleBooks] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [Grades] (
        [Id] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Grades] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [Guardians] (
        [Id] uniqueidentifier NOT NULL,
        [FullName] nvarchar(200) NOT NULL,
        [PhoneNumber] nvarchar(25) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Guardians] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [Servants] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Servants] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Servants_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [Students] (
        [Id] uniqueidentifier NOT NULL,
        [StudentCode] nvarchar(50) NOT NULL,
        [FullName] nvarchar(200) NOT NULL,
        [PhoneNumber] nvarchar(25) NOT NULL,
        [UserId] uniqueidentifier NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_Students] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Students_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [BibleChapters] (
        [Id] uniqueidentifier NOT NULL,
        [BookId] uniqueidentifier NOT NULL,
        [Number] int NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_BibleChapters] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_BibleChapters_BibleBooks_BookId] FOREIGN KEY ([BookId]) REFERENCES [BibleBooks] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [ChurchClasses] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [GradeId] uniqueidentifier NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [Description] nvarchar(1000) NULL,
        [Disabled] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ChurchClasses] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ChurchClasses_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ChurchClasses_Grades_GradeId] FOREIGN KEY ([GradeId]) REFERENCES [Grades] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [StudentFamilyAssignments] (
        [Id] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [FromDate] date NOT NULL,
        [ToDate] date NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_StudentFamilyAssignments] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_StudentFamilyAssignments_Dates] CHECK ([ToDate] IS NULL OR [ToDate] > [FromDate]),
        CONSTRAINT [FK_StudentFamilyAssignments_Families_FamilyId] FOREIGN KEY ([FamilyId]) REFERENCES [Families] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_StudentFamilyAssignments_Students_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Students] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [StudentGuardians] (
        [Id] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [GuardianId] uniqueidentifier NOT NULL,
        [Relationship] nvarchar(10) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_StudentGuardians] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_StudentGuardians_Relationship] CHECK ([Relationship] IN ('Father','Mother')),
        CONSTRAINT [FK_StudentGuardians_Guardians_GuardianId] FOREIGN KEY ([GuardianId]) REFERENCES [Guardians] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_StudentGuardians_Students_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Students] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [StudentPrivateInformation] (
        [Id] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [Address] nvarchar(350) NULL,
        [BirthDate] date NULL,
        [ConfessionFatherName] nvarchar(200) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_StudentPrivateInformation] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_StudentPrivateInformation_Students_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Students] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [StudentServantAssignments] (
        [Id] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [ServantId] uniqueidentifier NOT NULL,
        [FromDate] date NOT NULL,
        [ToDate] date NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_StudentServantAssignments] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_StudentServantAssignments_Dates] CHECK ([ToDate] IS NULL OR [ToDate] > [FromDate]),
        CONSTRAINT [FK_StudentServantAssignments_Servants_ServantId] FOREIGN KEY ([ServantId]) REFERENCES [Servants] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_StudentServantAssignments_Students_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Students] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [BibleVerses] (
        [Id] uniqueidentifier NOT NULL,
        [ChapterId] uniqueidentifier NOT NULL,
        [Number] int NOT NULL,
        [Text] nvarchar(4000) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_BibleVerses] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_BibleVerses_BibleChapters_ChapterId] FOREIGN KEY ([ChapterId]) REFERENCES [BibleChapters] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [ReadingMarks] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [ChapterId] uniqueidentifier NOT NULL,
        [Verse] int NOT NULL,
        [MarkedAt] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ReadingMarks] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ReadingMarks_BibleChapters_ChapterId] FOREIGN KEY ([ChapterId]) REFERENCES [BibleChapters] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ReadingMarks_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [ClassServants] (
        [Id] uniqueidentifier NOT NULL,
        [ClassId] uniqueidentifier NOT NULL,
        [ServantId] uniqueidentifier NOT NULL,
        [FromDate] date NOT NULL,
        [ToDate] date NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_ClassServants] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_ClassServants_Dates] CHECK ([ToDate] IS NULL OR [ToDate] > [FromDate]),
        CONSTRAINT [FK_ClassServants_ChurchClasses_ClassId] FOREIGN KEY ([ClassId]) REFERENCES [ChurchClasses] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ClassServants_Servants_ServantId] FOREIGN KEY ([ServantId]) REFERENCES [Servants] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE TABLE [StudentClassEnrollments] (
        [Id] uniqueidentifier NOT NULL,
        [ClassId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [FromDate] date NOT NULL,
        [ToDate] date NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_StudentClassEnrollments] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_StudentClassEnrollments_Dates] CHECK ([ToDate] IS NULL OR [ToDate] > [FromDate]),
        CONSTRAINT [FK_StudentClassEnrollments_ChurchClasses_ClassId] FOREIGN KEY ([ClassId]) REFERENCES [ChurchClasses] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_StudentClassEnrollments_Students_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Students] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_BibleBooks_Edition_Code] ON [BibleBooks] ([Edition], [Code]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_BibleChapters_BookId_Number] ON [BibleChapters] ([BookId], [Number]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_BibleVerses_ChapterId_Number] ON [BibleVerses] ([ChapterId], [Number]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_ChurchClasses_FamilyId] ON [ChurchClasses] ([FamilyId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ChurchClasses_FamilyId_GradeId_Name] ON [ChurchClasses] ([FamilyId], [GradeId], [Name]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_ChurchClasses_GradeId] ON [ChurchClasses] ([GradeId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ClassServants_ClassId_ServantId] ON [ClassServants] ([ClassId], [ServantId]) WHERE [ToDate] IS NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ClassServants_ClassId_ServantId_FromDate] ON [ClassServants] ([ClassId], [ServantId], [FromDate]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_ClassServants_ServantId] ON [ClassServants] ([ServantId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Grades_Name] ON [Grades] ([Name]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_ReadingMarks_ChapterId] ON [ReadingMarks] ([ChapterId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_ReadingMarks_UserId_ChapterId_Verse] ON [ReadingMarks] ([UserId], [ChapterId], [Verse]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_ReadingMarks_UserId_MarkedAt] ON [ReadingMarks] ([UserId], [MarkedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Servants_UserId] ON [Servants] ([UserId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_StudentClassEnrollments_ClassId] ON [StudentClassEnrollments] ([ClassId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_StudentClassEnrollments_StudentId] ON [StudentClassEnrollments] ([StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentClassEnrollments_StudentId_ClassId] ON [StudentClassEnrollments] ([StudentId], [ClassId]) WHERE [ToDate] IS NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentClassEnrollments_StudentId_ClassId_FromDate] ON [StudentClassEnrollments] ([StudentId], [ClassId], [FromDate]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_StudentFamilyAssignments_FamilyId] ON [StudentFamilyAssignments] ([FamilyId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentFamilyAssignments_StudentId] ON [StudentFamilyAssignments] ([StudentId]) WHERE [ToDate] IS NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentFamilyAssignments_StudentId_FromDate] ON [StudentFamilyAssignments] ([StudentId], [FromDate]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_StudentGuardians_GuardianId] ON [StudentGuardians] ([GuardianId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentGuardians_StudentId_GuardianId] ON [StudentGuardians] ([StudentId], [GuardianId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentGuardians_StudentId_Relationship] ON [StudentGuardians] ([StudentId], [Relationship]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentPrivateInformation_StudentId] ON [StudentPrivateInformation] ([StudentId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_Students_FullName] ON [Students] ([FullName]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Students_StudentCode] ON [Students] ([StudentCode]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Students_UserId] ON [Students] ([UserId]) WHERE [UserId] IS NOT NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    CREATE INDEX [IX_StudentServantAssignments_ServantId] ON [StudentServantAssignments] ([ServantId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentServantAssignments_StudentId_ServantId] ON [StudentServantAssignments] ([StudentId], [ServantId]) WHERE [ToDate] IS NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_StudentServantAssignments_StudentId_ServantId_FromDate] ON [StudentServantAssignments] ([StudentId], [ServantId], [FromDate]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217230051_ScriptureAndChurchManagement'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261217230051_ScriptureAndChurchManagement', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218094922_WidenContentAuditFromTo'
)
BEGIN
    DECLARE @var1 nvarchar(max);
    SELECT @var1 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[ContentAudits]') AND [c].[name] = N'To');
    IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [ContentAudits] DROP CONSTRAINT ' + @var1 + ';');
    ALTER TABLE [ContentAudits] ALTER COLUMN [To] nvarchar(512) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218094922_WidenContentAuditFromTo'
)
BEGIN
    DECLARE @var2 nvarchar(max);
    SELECT @var2 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[ContentAudits]') AND [c].[name] = N'From');
    IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [ContentAudits] DROP CONSTRAINT ' + @var2 + ';');
    ALTER TABLE [ContentAudits] ALTER COLUMN [From] nvarchar(512) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218094922_WidenContentAuditFromTo'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261218094922_WidenContentAuditFromTo', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040213_ReelMetadata'
)
BEGIN
    ALTER TABLE [Posts] ADD [DurationSeconds] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040213_ReelMetadata'
)
BEGIN
    ALTER TABLE [Posts] ADD [ThumbnailUrl] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040213_ReelMetadata'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261219040213_ReelMetadata', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040535_LegacyEngagement'
)
BEGIN
    CREATE TABLE [LegacyChallengeProgresses] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [ChallengeId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [JoinedAt] datetime2 NOT NULL,
        [CompletedAt] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_LegacyChallengeProgresses] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LegacyChallengeProgresses_Challenges_ChallengeId] FOREIGN KEY ([ChallengeId]) REFERENCES [Challenges] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_LegacyChallengeProgresses_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040535_LegacyEngagement'
)
BEGIN
    CREATE TABLE [LegacySpins] (
        [Id] uniqueidentifier NOT NULL,
        [FamilyId] uniqueidentifier NOT NULL,
        [StudentId] uniqueidentifier NOT NULL,
        [DayKey] nvarchar(16) NOT NULL,
        [SegmentIndex] int NOT NULL,
        [Points] int NOT NULL,
        [At] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_LegacySpins] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LegacySpins_Users_StudentId] FOREIGN KEY ([StudentId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040535_LegacyEngagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_LegacyChallengeProgresses_ChallengeId_StudentId] ON [LegacyChallengeProgresses] ([ChallengeId], [StudentId]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040535_LegacyEngagement'
)
BEGIN
    CREATE INDEX [IX_LegacyChallengeProgresses_StudentId] ON [LegacyChallengeProgresses] ([StudentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040535_LegacyEngagement'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_LegacySpins_StudentId_DayKey] ON [LegacySpins] ([StudentId], [DayKey]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219040535_LegacyEngagement'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261219040535_LegacyEngagement', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Users] ADD [BioEn] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Users] ADD [ConfessionChurchEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Users] ADD [ConfessionFatherEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Stages] ADD [NameEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [ShopProducts] ADD [DescriptionEn] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [ShopOrders] ADD [NoteEn] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Posts] ADD [TextEn] nvarchar(4000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [PointsTransactions] ADD [ReasonEn] nvarchar(300) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Notifications] ADD [BodyEn] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Notifications] ADD [TitleEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Groups] ADD [NameEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Families] ADD [DescriptionEn] nvarchar(2000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Families] ADD [NameEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Families] ADD [TaglineEn] nvarchar(300) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Events] ADD [DescriptionEn] nvarchar(2000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Events] ADD [LocationEn] nvarchar(300) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Events] ADD [TitleEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [CurrencyTransactions] ADD [NoteEn] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Conversations] ADD [TitleEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [ContentReports] ADD [ReasonEn] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [Churches] ADD [NameEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [ChatMessages] ADD [TextEn] nvarchar(2000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    ALTER TABLE [AttendanceSessions] ADD [TitleEn] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Users_NationalId] ON [Users] ([NationalId]) WHERE [NationalId] IS NOT NULL AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    WITH numbered AS (
        SELECT Id, ROW_NUMBER() OVER (ORDER BY Id) AS rn
        FROM Users
        WHERE NationalId IS NULL
    )
    UPDATE u
    SET NationalId = '3' + RIGHT('0000000000000' + CAST(n.rn AS VARCHAR(13)), 13)
    FROM Users u
    INNER JOIN numbered n ON n.Id = u.Id;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221081707_BilingualAndNationalId'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221081707_BilingualAndNationalId', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221100000_BilingualChallengeSubmissionText'
)
BEGIN
    ALTER TABLE [ChallengeSubmissions] ADD [TextEn] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221100000_BilingualChallengeSubmissionText'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221100000_BilingualChallengeSubmissionText', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221120000_ContentShareContentLookup'
)
BEGIN
    CREATE INDEX [IX_ContentShares_ContentId] ON [ContentShares] ([ContentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221120000_ContentShareContentLookup'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221120000_ContentShareContentLookup', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    CREATE TABLE [FootballTeams] (
        [Id] uniqueidentifier NOT NULL,
        [Category] nvarchar(24) NOT NULL,
        [Kind] nvarchar(24) NOT NULL,
        [Name] nvarchar(200) NOT NULL,
        [Country] nvarchar(120) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_FootballTeams] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    CREATE INDEX [IX_FootballTeams_Category_Name] ON [FootballTeams] ([Category], [Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    CREATE INDEX [IX_FootballTeams_Category_Country_Name] ON [FootballTeams] ([Category], [Country], [Name]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    ALTER TABLE [Users] ADD [EgyptianFootballTeamId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    ALTER TABLE [Users] ADD [InternationalFootballTeamId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    CREATE INDEX [IX_Users_EgyptianFootballTeamId] ON [Users] ([EgyptianFootballTeamId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    CREATE INDEX [IX_Users_InternationalFootballTeamId] ON [Users] ([InternationalFootballTeamId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    ALTER TABLE [Users] ADD CONSTRAINT [FK_Users_FootballTeams_EgyptianFootballTeamId] FOREIGN KEY ([EgyptianFootballTeamId]) REFERENCES [FootballTeams] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    ALTER TABLE [Users] ADD CONSTRAINT [FK_Users_FootballTeams_InternationalFootballTeamId] FOREIGN KEY ([InternationalFootballTeamId]) REFERENCES [FootballTeams] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] ON;
    EXEC(N'INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''4b4c8f76-19d2-5a12-8680-b6dff61b037c'', N''egyptian'', N''club'', N''Abu Qir Fertilizers'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19860df5-3386-58bf-a601-1f3506d6d18b'', N''egyptian'', N''club'', N''Al Ahly'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a529637f-2e1f-5628-a262-86fca7f418da'', N''egyptian'', N''club'', N''Al Ittihad Al Sakandary'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a40d09a8-c923-59be-8509-9c807eb79fd4'', N''egyptian'', N''club'', N''Al Masry SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4583b916-9a52-5c37-90aa-a38b0938be54'', N''egyptian'', N''club'', N''Al Mokawloon Al Arab'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5d95ceea-dfcd-582a-9da0-38c90c8459f0'', N''egyptian'', N''club'', N''Aswan SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7671a1dc-d203-5cc9-b7e6-62b97e24e815'', N''egyptian'', N''club'', N''Asyut Petroleum'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b36afb64-b538-5b95-992b-15087ad279e8'', N''egyptian'', N''club'', N''Baladiyat El Mahalla'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c15eb646-1fe7-5467-a7e8-37b608e251e0'', N''egyptian'', N''club'', N''Ceramica Cleopatra'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''985ad48f-e821-5462-af7d-9f1e191f4200'', N''egyptian'', N''club'', N''Eastern Company'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b49d31c-6124-575c-97eb-4e622e4dd0ce'', N''egyptian'', N''club'', N''El Dakhleya'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a9b4651c-821b-5a30-a53e-22feed7da29a'', N''egyptian'', N''club'', N''El Entag El Harby'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c61a5a81-70d5-56dc-97e8-123737764454'', N''egyptian'', N''club'', N''El Gouna'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''92da41f8-cc51-5eba-97d3-4d39dc2a682e'', N''egyptian'', N''club'', N''El Mansoura SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c28c8fa-a192-5839-92bc-2bc24b8b84d8'', N''egyptian'', N''club'', N''El Olympi'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''edf4e62a-f6c9-53af-9730-5d6dbdb3180e'', N''egyptian'', N''club'', N''El Qanah SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cffac773-51bc-552f-863c-b0d86600a115'', N''egyptian'', N''club'', N''ENPPI SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7302c8de-6930-5960-ad38-c1a25ba37199'', N''egyptian'', N''club'', N''Ghazl El Mahalla'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16d90caa-4964-5785-a28d-eb34f6c60b0b'', N''egyptian'', N''club'', N''Haras El Hodood'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''02f49557-4dfd-588f-a055-e1952d04f7d7'', N''egyptian'', N''club'', N''Ismaily'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b567b474-e219-5934-8eb9-f500afa7842c'', N''egyptian'', N''club'', N''Ittihad El Shorta'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''166e85cc-27fa-5690-aab3-d29a6cd9b4d1'', N''egyptian'', N''club'', N''Misr El Makasa'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''75d2359c-22df-57a2-83fd-b4eb08123c7f'', N''egyptian'', N''club'', N''Modern Sport FC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7213a9e0-6733-5520-abd2-180e80504d36'', N''egyptian'', N''club'', N''National Bank SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6f2e772e-3b36-5b61-a96b-a1936ce8e045'', N''egyptian'', N''club'', N''Petrojet'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''87c42950-b36a-523f-ae64-5c3e236f4454'', N''egyptian'', N''club'', N''Pharco FC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a94a506d-3498-50ea-ad74-2194fc7e427e'', N''egyptian'', N''club'', N''Pyramids FC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8346eed7-e1eb-5962-a2aa-1575d677975d'', N''egyptian'', N''club'', N''Smouha SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a410593e-c534-5b68-aaee-f3bc72ded076'', N''egyptian'', N''club'', N''Tala''''ea El Gaish'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1bf8da13-83ba-5c36-ada6-3d8de1ad5e1a'', N''egyptian'', N''club'', N''Tanta SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''48432f80-77f7-52ac-a6b3-d4bbfd996f4e'', N''egyptian'', N''club'', N''Telephonat Bani Sweif'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ed489110-e4ba-5de5-a902-de7e95ea66cc'', N''egyptian'', N''club'', N''Tersana SC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e2d6d723-db4a-5885-8891-c08d52502e68'', N''egyptian'', N''club'', N''Wadi Degla'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''94b8b5fb-0a0c-54ad-8a6e-363d630e8345'', N''egyptian'', N''club'', N''Zamalek'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''db1d1dad-9677-5dd2-9f6a-15c7c172d31f'', N''egyptian'', N''club'', N''ZED FC'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa57c1a1-4bb0-5d8a-80c1-bc2049500ff0'', N''international'', N''national_team'', N''Afghanistan'', N''Afghanistan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7781dc26-f8d0-5720-b969-82621c8b639e'', N''international'', N''club'', N''AF Elbasani'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dc93b8a8-2df3-599f-8f21-0b6a05deb0fc'', N''international'', N''national_team'', N''Albania'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''03d84cc1-85c7-5910-8833-476e73317508'', N''international'', N''club'', N''FC Dinamo City'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8df3c23-5df6-5c50-a6cb-3e4ceda18cc8'', N''international'', N''club'', N''FC Kamza'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''40b4d772-386b-56bb-a9aa-bcc61a507d3b'', N''international'', N''club'', N''FK Bylis'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3ac4b56-2e75-5c53-8a92-f9824b796276'', N''international'', N''club'', N''FK Kukësi'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''e963502a-2986-5d3c-958c-8717df66b4f3'', N''international'', N''club'', N''FK Partizani Tirana'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e951207-e3fa-5b78-82e9-4cc591663609'', N''international'', N''club'', N''KF Apolonia'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6be5b0a8-5fdd-57fa-8afe-c3c9065b69d3'', N''international'', N''club'', N''KF Egnatia'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73000cba-1e82-5260-847d-d53b45c5be87'', N''international'', N''club'', N''KF Elbasani'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c879d919-531e-588e-a44f-19835dd54e32'', N''international'', N''club'', N''KF Laçi'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb8da04f-a739-5091-8c6b-af42e913577a'', N''international'', N''club'', N''KF Tirana'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6ef06012-2c19-5e4a-a72c-0fac2484a3e3'', N''international'', N''club'', N''KF Tomori'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''94213856-0681-5823-a76b-20a9bdfbddad'', N''international'', N''club'', N''KF Vllaznia'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e24f8972-2631-54db-af64-0a7d9cfe78cc'', N''international'', N''club'', N''KS Flamurtari'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d8a111d8-e7bd-55d2-ad3d-caac7b4cbb0c'', N''international'', N''club'', N''KS Luftëtari'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f6f2bbd8-f236-55d6-b6c2-91baf2c36c4a'', N''international'', N''club'', N''KS Skënderbeu'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''745404aa-6912-59e4-8f55-a98271c92368'', N''international'', N''club'', N''KS Teuta'', N''Albania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01d93e8b-6d79-5c01-a535-9afbba9f9f27'', N''international'', N''national_team'', N''Algeria'', N''Algeria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''81348cba-1e8b-53cd-b50d-da039b39200e'', N''international'', N''national_team'', N''American Samoa'', N''American Samoa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dcaa1c6b-af17-59f1-a0e0-ba1b9879a4eb'', N''international'', N''national_team'', N''Andorra'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4e56126b-f112-5e4d-bfd6-9e733a31286b'', N''international'', N''club'', N''Atlètic Club d''''Escaldes'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bdac11e8-987b-5d64-8fee-d4407563e693'', N''international'', N''club'', N''CE Carroi'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93d7f2ba-74ac-51d0-b1ac-ca72f8b989e2'', N''international'', N''club'', N''CE Principat (1989-2015)'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''81ffafb8-fe7d-5e2a-a23b-833dd5a480ad'', N''international'', N''club'', N''CF Esperança d''''Andorra'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''94841281-de0d-5ed0-9fa6-b08cbac29c6f'', N''international'', N''club'', N''Constellació Esportiva (1998-2000)'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c476477c-bc73-515d-ae5c-72610aef4e03'', N''international'', N''club'', N''FC Andorra'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''78947eff-6e2b-5255-9b14-e10cad3bc208'', N''international'', N''club'', N''FC Encamp'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''60ac82c3-5b00-5d67-822d-8dad94235f10'', N''international'', N''club'', N''FC Lusitans'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f3422753-5d86-5ba8-835e-211d44501d5a'', N''international'', N''club'', N''FC Ordino'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c660a434-466d-5c38-a616-50dfabfa8ec9'', N''international'', N''club'', N''FC Pas de la Casa'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e6ce7baf-7070-5a67-9003-17b294dbf3ab'', N''international'', N''club'', N''FC Rànger''''s'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18c85f18-c814-5205-9539-cca704e3b394'', N''international'', N''club'', N''FC Santa Coloma'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b8757db-a7c4-5a4a-9979-8c3609a5f2c8'', N''international'', N''club'', N''Inter Club d''''Escaldes'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2b3b024-98a1-50cb-bc69-95c7a85043b7'', N''international'', N''club'', N''Penya Encarnada'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e7603259-85d7-5bf1-b3fc-ee6eafbf247b'', N''international'', N''club'', N''UE Sant Julià'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dfc206a4-9568-556c-87f9-43f1a51419ab'', N''international'', N''club'', N''UE Santa Coloma'', N''Andorra'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''609e08a5-f9b6-5ae6-b6fa-a8c6953c6409'', N''international'', N''national_team'', N''Angola'', N''Angola'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''61504d59-633f-5c2a-bfd5-97d6584c7a07'', N''international'', N''club'', N''ALHCS Spartan FC'', N''Anguilla'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e403d7fe-3df0-5401-9848-427f97c306f4'', N''international'', N''national_team'', N''Anguilla'', N''Anguilla'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3973d688-ab4c-553a-8e79-d3de84c799ce'', N''international'', N''club'', N''Diamond FC'', N''Anguilla'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2c401a46-897a-55fc-ac60-daae96c776b1'', N''international'', N''club'', N''Docks United FC'', N''Anguilla'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f7ea4e0f-530b-5986-8b30-35d4396435a9'', N''international'', N''club'', N''Kicks United FC'', N''Anguilla'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f2541c6a-e90e-56fa-bb77-14c6fbc0004e'', N''international'', N''club'', N''Roaring Lions FC'', N''Anguilla'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b43ab39-0e10-551f-a412-f62f7acf6a10'', N''international'', N''club'', N''Salsa Ballers FC'', N''Anguilla'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''51e457e9-aa48-53dc-892b-dde9b368c634'', N''international'', N''national_team'', N''Antigua and Barbuda'', N''Antigua and Barbuda'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5dedd1bc-0381-537e-81a9-0ed25e5b6a29'', N''international'', N''club'', N''Agropecuario Argentino'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5f389a2b-85a3-5609-b4f5-1ef92b89da28'', N''international'', N''club'', N''All Boys'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''6c163119-6b20-5a76-9eef-27e32204613b'', N''international'', N''club'', N''Almagro'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9407c9c7-0119-5d82-996b-90f8d5ee055e'', N''international'', N''club'', N''Alvarado'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3af9b295-293a-55ef-9079-14a5b37bb6d1'', N''international'', N''national_team'', N''Argentina'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f33a49ca-8ceb-5641-91e2-c7c98fad2316'', N''international'', N''club'', N''Argentinos Juniors'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6a048eab-a719-59f9-be01-94b2a88b4900'', N''international'', N''club'', N''Arsenal de Sarandí'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8d43546-bb10-530d-95b8-3d848f35d195'', N''international'', N''club'', N''Atlanta'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70523e30-b11d-5679-9b2e-259863373eca'', N''international'', N''club'', N''Atlético Rafaela'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''84c00ddd-0ccd-5bda-bd25-423afc72e522'', N''international'', N''club'', N''Atlético Tucumán'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6950b151-6658-5a61-8969-d2aef6c79355'', N''international'', N''club'', N''Barracas Central'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''75dd2286-2454-54a9-8640-1367ddb305a5'', N''international'', N''club'', N''Boca Juniors'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2371f639-7c7d-5d3a-9c6f-fa1f28cff449'', N''international'', N''club'', N''Brown'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7c0a9554-d509-5bb1-815d-f1405904d01c'', N''international'', N''club'', N''CA Independiente de Avellaneda'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''85dc75bd-a77f-537e-96fa-c383cef495d9'', N''international'', N''club'', N''CA Lanús'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8da38eb2-0ce3-567d-bc9d-5f1747ff53a7'', N''international'', N''club'', N''CA Los Andes'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''78e065ba-4c29-5178-88ce-945fbf7487a0'', N''international'', N''club'', N''CA Tigre'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b0bd031-ff5c-59ce-bcaa-29213f69942c'', N''international'', N''club'', N''Central Córdoba'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8fd6de89-136b-56ec-9635-1478c8a592a9'', N''international'', N''club'', N''Chacarita Juniors'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9129ca5d-a788-544c-877f-6bf086264324'', N''international'', N''club'', N''Chaco For Ever'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0995f4a2-ac52-591c-add3-bb701320c601'', N''international'', N''club'', N''Club Atlético Aldosivi'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1d50070f-0654-51ed-b4c9-537999ae0feb'', N''international'', N''club'', N''Club Atlético Banfield'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ea995bc5-e8ff-500f-b60f-edcaa5d8e298'', N''international'', N''club'', N''Club Atlético Belgrano'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0a5c3e8f-690b-56c5-b972-5439370645f6'', N''international'', N''club'', N''Colón Santa Fe'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''07ae06b5-523a-5e43-9a29-ade8b83b9696'', N''international'', N''club'', N''Crucero del Norte'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a8f1a67-3dee-5666-a47f-3ba725f0889f'', N''international'', N''club'', N''Defensa y Justicia'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7462d2c0-2e0f-5443-b5ff-54d95debd109'', N''international'', N''club'', N''Defensores de Belgranes'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe81b979-a8f6-57c6-b4e6-1bbcb5cd7f86'', N''international'', N''club'', N''Deportivo Español'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a8c6caa-30d3-5153-a3b1-67999af0b957'', N''international'', N''club'', N''Deportivo Mandiyú'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c8586b5e-b9d5-5109-91b5-fc49d9bf7fc9'', N''international'', N''club'', N''Deportivo Morón'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f2b657b9-dfdd-59a8-8e02-58232491def1'', N''international'', N''club'', N''Deportivo Riestra'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5cfc4d84-3b3a-50bb-abbb-73d740b731b2'', N''international'', N''club'', N''Estudiantes de Buenos Aires'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18527764-02d6-5167-93f0-6ff95eabda47'', N''international'', N''club'', N''Estudiantes de Río Cuarto'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d7f89e84-46e1-5709-a421-94ac9e2893ae'', N''international'', N''club'', N''Estudiantes LP'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ffd275a8-5e77-5c26-ae9a-9dbe79628465'', N''international'', N''club'', N''Ferro Carril Oeste'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72d817b0-1a01-5621-9478-ea9aeb225365'', N''international'', N''club'', N''Gimnasia y Esgrima de Jujuy'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''706c4c20-c7b5-5bca-8a7b-853dfb3c093c'', N''international'', N''club'', N''Gimnasia y Esgrima de Mendoza'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''58c4c4ae-3f28-5966-9736-cdd6d582e3c5'', N''international'', N''club'', N''Gimnasia y Esgrima LP'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bab2d0c2-ec8d-52f4-b141-576e01c9d030'', N''international'', N''club'', N''Gimnasia y Tiro'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''341dce5e-289b-5d35-a800-c9392aca428b'', N''international'', N''club'', N''Godoy Cruz'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c581f86d-d739-5292-8404-1e0e2f0a7eba'', N''international'', N''club'', N''Guillermo Brown'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8887deec-73f1-50ce-ade6-cda69120e6ac'', N''international'', N''club'', N''Huracán'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''730087f6-5ffd-5ad5-ae1b-51e3613e059a'', N''international'', N''club'', N''Huracán Corrientes'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ea0b9a43-f931-5283-af4a-0a8497174100'', N''international'', N''club'', N''Huracán de Tres Arroyos'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''082c2e65-3af9-5a7b-8c97-f6ec9ecc72c7'', N''international'', N''club'', N''Independiente Rivadavia'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73f8e7f4-67ac-5c24-90aa-960242cebf16'', N''international'', N''club'', N''Instituto'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b42c7b8c-e0d8-54e4-b464-5e25dde7e9cf'', N''international'', N''club'', N''Mitre'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a65cc8c-4a04-5278-8688-7977049a5aa2'', N''international'', N''club'', N''Newell''''s Old Boys'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6420d917-391d-57cf-a890-4a6cd6f33e75'', N''international'', N''club'', N''Nueva Chicago'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''991168ec-8e1d-579f-9c39-c1c8542a047e'', N''international'', N''club'', N''Olimpo Bahía Blanca'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de20eec0-fc5c-5e15-8460-5ccbe861035d'', N''international'', N''club'', N''Patronato'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d301dc81-2908-5a45-8b25-8e875b6c768f'', N''international'', N''club'', N''Platense'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b45584d7-4183-501b-9a2b-da2431a82d3d'', N''international'', N''club'', N''Quilmes AC'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c636a10-4d49-55f5-84b0-895a783f95ba'', N''international'', N''club'', N''Racing Club'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01da42e6-c899-5c14-842c-78b68dd81cda'', N''international'', N''club'', N''River Plate'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0d386ae-a154-50ab-b9c9-bc8fb2ab9362'', N''international'', N''club'', N''Rosario Central'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''954b3ecb-ac69-5f6b-8905-9a2f46838acb'', N''international'', N''club'', N''San Lorenzo'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5d2cc1bb-2cf2-51fa-98a8-ef827acc5254'', N''international'', N''club'', N''San Martín de Tucumán'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c29dce66-e2c7-5146-b517-cbcc4dad0689'', N''international'', N''club'', N''San Martín San Juan'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb19b0a3-4efd-5886-ab02-0b9c9b75afd4'', N''international'', N''club'', N''Santamarina'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e61a0135-93ed-5479-9cc9-f27956efba05'', N''international'', N''club'', N''Sarmiento Junín'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3139aff9-8603-514e-a8e9-971ff52466d3'', N''international'', N''club'', N''Talleres de Córdoba'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa0d20ed-c74e-5f88-b5d7-bb0066fae071'', N''international'', N''club'', N''Temperley'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f312b775-b88a-5e92-883a-e13e031d110e'', N''international'', N''club'', N''Tiro Federal'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f0602535-1cba-5e21-85bf-2560125ef946'', N''international'', N''club'', N''Unión Santa Fe'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7c75e4ae-9b9f-558b-ad86-ee4655d43eb2'', N''international'', N''club'', N''Villa Dálmine'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''734551cc-72ff-5ae1-bc0d-d21e7500475d'', N''international'', N''club'', N''Vélez Sarsfield'', N''Argentina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''db98c85d-e03e-5bc7-8114-1a4e616edbab'', N''international'', N''club'', N''Alashkert FC'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5537abbc-ebed-5e96-9ea7-7cf2dc497215'', N''international'', N''club'', N''Araks Ararat (-2005)'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''018e0020-dfa2-5df2-970a-f6cccbcea8e6'', N''international'', N''club'', N''Ararat-Armenia FC'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16696210-cdd4-5201-8db1-5c6261472324'', N''international'', N''national_team'', N''Armenia'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a1e9f66-1f62-552c-8300-dcc2862b3eb5'', N''international'', N''club'', N''FC Ararat Yerevan'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f49ef88b-e981-541f-a41f-78d0151dd5fa'', N''international'', N''club'', N''FC BKMA Yerevan'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0a6e1982-9310-5ec0-88fb-b270a84d528f'', N''international'', N''club'', N''FC Gandzasar Kapan'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c29e3d8-26ce-55a4-b829-e5e93baf3258'', N''international'', N''club'', N''FC Noah'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b9f4b6d0-8346-5925-af99-f96c64195ed7'', N''international'', N''club'', N''FC Pyunik'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa9d540a-1f2b-5394-8ca4-ec7b51033228'', N''international'', N''club'', N''FC Van'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7725e96f-4656-55f0-afdb-01055d7b0b5b'', N''international'', N''club'', N''FC Yerevan'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''14bbb243-de64-5e8e-bbeb-bd022fd2a98a'', N''international'', N''club'', N''Kilikia FC (1992-2011)'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''29e0dcad-85ea-5752-9add-d67d7015725d'', N''international'', N''club'', N''Zvartnots-AAL FC (1997-2003)'', N''Armenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''171e97f3-11b5-5959-9f4a-2bce1259c4ce'', N''international'', N''national_team'', N''Aruba'', N''Aruba'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4d8ff554-4e57-5fbc-a915-1a62a78c9fcc'', N''international'', N''club'', N''Adelaide United'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f2148eda-8d2f-5fea-90b4-f84e480480ff'', N''international'', N''national_team'', N''Australia'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''995f0b7f-c9e5-5066-ba89-c82564f822f3'', N''international'', N''club'', N''Brisbane Roar'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0adde229-47ef-5aae-8750-4769afa25849'', N''international'', N''club'', N''Central Coast Mariners'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bac78a86-abcf-5040-8125-4fd4573ce45b'', N''international'', N''club'', N''Melbourne City FC'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''d35a3e13-e116-54f0-b58c-84d666518bf1'', N''international'', N''club'', N''Melbourne Victory'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''410723a0-022e-5c2b-86f0-ed835da58d5c'', N''international'', N''club'', N''Newcastle United Jets'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fc47244d-0e75-5af9-a76e-13c88e571c9d'', N''international'', N''club'', N''Perth Glory'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''919a6d82-17a4-586e-8764-fb609cb78066'', N''international'', N''club'', N''Sydney FC'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a3dc6f19-c223-550a-bf1a-4ec3c9fcc23b'', N''international'', N''club'', N''Western Sydney Wanderers'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4fd79f2e-48d0-5657-9531-6a232794a48b'', N''international'', N''club'', N''Western United'', N''Australia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''357ea3ce-fae6-5eeb-9bf1-52e6f478156a'', N''international'', N''club'', N''1. SC Sollenau'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''acdcf5f9-b24b-5919-9a62-3951b8ff2a07'', N''international'', N''club'', N''1. Wiener Neustädter SC'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8c9d331b-aaf3-563a-bc00-88e208b671fc'', N''international'', N''club'', N''ASK Ebreichsdorf'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''83e5ad90-f8a5-5cfd-8d87-0ee29ceda0bb'', N''international'', N''club'', N''ASK Elektra Wien (-2021)'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''45a3fae8-13fd-5301-9e33-d97bb31fa9bb'', N''international'', N''club'', N''ASK Klagenfurt'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5b61524-1c2e-531a-bce4-ca0165819b95'', N''international'', N''club'', N''ASK Voitsberg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f6e36db9-028d-5654-b706-c78c460ac71f'', N''international'', N''club'', N''ASK-BSC Bruck/Leitha'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3a1c3ad3-977d-5e4c-a20e-5f5b9d188f29'', N''international'', N''club'', N''ASKÖ Donau Linz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''612dad20-fad9-537b-8e60-fe13ca18d15d'', N''international'', N''club'', N''ASKÖ Gmünd'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a72df632-9dcc-5daf-870f-8bce5889e516'', N''international'', N''club'', N''ASKÖ Pasching (1946-2007)'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf45b0c1-3cc7-57c9-97b1-1ed685e7f676'', N''international'', N''club'', N''ASV Annabichler SV 1923'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70983eab-b2d9-5334-a6b0-98c05f52d9b4'', N''international'', N''club'', N''ASV Draßburg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb375a1b-4717-5c04-a25f-9ddaca31943e'', N''international'', N''club'', N''ASV Schrems'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18b3a40f-f7e7-5cfc-ab5d-5e7158459a2e'', N''international'', N''club'', N''ATSV Stadl-Paura'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8875ab0d-b784-51f1-9f15-37478c4345c7'', N''international'', N''club'', N''ATSV Wolfsberg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ef986411-fb5a-519c-ba26-69f9228246ad'', N''international'', N''club'', N''ATUS Ferlach'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''92b1e942-3512-5029-8878-09e9c58cd888'', N''international'', N''club'', N''ATUS Velden'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fab4b1d0-489b-5e7f-9af7-04fba939c575'', N''international'', N''national_team'', N''Austria'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9011149f-8087-584a-ba61-34c8aa177f24'', N''international'', N''club'', N''Austria Klagenfurt'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b253642-8963-576e-9ba8-5c1b08a825ba'', N''international'', N''club'', N''Austria Kärnten (2007-2010)'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''579fae97-57fb-51b9-9f60-0665886a8392'', N''international'', N''club'', N''Austria Lustenau'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0126f5d9-0cfd-5e7e-98fa-3183974fa9cd'', N''international'', N''club'', N''Austria Salzburg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''410a9b3f-a080-5bd0-a2a4-69f3e8f7c0a1'', N''international'', N''club'', N''Deutschlandsberger SC'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0ff742de-2a1c-5715-9ba1-f9db56be2137'', N''international'', N''club'', N''Dornbirner SV'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''28e506ac-628c-5f7d-9f13-b7788af3aa5a'', N''international'', N''club'', N''DSV Leoben'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ba9c3878-29fc-5894-93a3-a4fc2596614d'', N''international'', N''club'', N''Favoritner AC'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a1787b83-4ef9-5c4f-84b0-a542e51003d2'', N''international'', N''club'', N''FC Admira Wacker Mödling'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c8a2d973-002b-57bd-ba8d-7e3a9bc400d3'', N''international'', N''club'', N''FC Blau-Weiß Linz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5d4e0e5d-34d5-5df4-a711-8fab3f3f422a'', N''international'', N''club'', N''FC Deutschkreutz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ffc62729-e61c-5c98-8e6d-fe20519d911c'', N''international'', N''club'', N''FC Dornbirn 1913'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16d9556e-da45-5e61-8d2e-fcb0835303d1'', N''international'', N''club'', N''FC Gleisdorf 09'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5ec3f0c0-bb3e-51d9-9e2e-950b8fe4a526'', N''international'', N''club'', N''FC Gratkorn'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8aaa6d46-543d-5e40-988c-8dba280ff2c2'', N''international'', N''club'', N''FC Hellas Kagran'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''00896c3a-a39f-5a18-a57c-98940932a59c'', N''international'', N''club'', N''FC Hertha Wels'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''accb4990-ac4a-5afd-873a-9302b22de523'', N''international'', N''club'', N''FC Juniors OÖ'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''75606421-5071-5035-9bd4-ef11e70f2e38'', N''international'', N''club'', N''FC Kitzbühel'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''ae181063-5461-51b3-a3de-d5130d7a235a'', N''international'', N''club'', N''FC Kufstein'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''32fb9c0c-bee3-58d4-a132-1f8009606be5'', N''international'', N''club'', N''FC Liefering'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''32fd89ca-4aaf-54f9-af36-da8bf9110f12'', N''international'', N''club'', N''FC Lustenau 07'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7d1776ba-a70b-5942-817b-449ba49bec3e'', N''international'', N''club'', N''FC Marchfeld'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5741336f-e573-5818-918c-dc36947d53db'', N''international'', N''club'', N''FC Mauerwerk'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1903e65d-1b13-505e-b042-6829b5fa235b'', N''international'', N''club'', N''FC Pasching'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21dc9e4d-8ebf-5afb-bfb1-cdb795ee87da'', N''international'', N''club'', N''FC RB Salzburg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e1802af6-9b05-5231-842c-9b768e2caf74'', N''international'', N''club'', N''FC Stahl Linz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3a9c7f0d-0d7d-58e2-afd4-721310f148cc'', N''international'', N''club'', N''FC Wacker Innsbruck'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0959980-9f21-5f28-a338-6d5018016dad'', N''international'', N''club'', N''FC Wels'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''40deaf4c-9c32-5c24-a357-7ea63b358dd0'', N''international'', N''club'', N''FC Zell am See'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''546a31e5-9ea6-58c4-b049-fbe7d7756d91'', N''international'', N''club'', N''FCM Traiskirchen'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''881acc12-e698-509d-b3bf-be56b6329038'', N''international'', N''club'', N''First Vienna FC'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a7ffbdcf-eef2-5946-ab33-0f93d3c6fe79'', N''international'', N''club'', N''FK Austria Wien'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8f436150-40b5-5700-9cac-25fb12b3ff50'', N''international'', N''club'', N''Floridsdorfer AC'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3c58fe25-0845-54b1-bde4-3084dc217eab'', N''international'', N''club'', N''Grazer AK'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''64ed9b6a-db9e-5a59-8d45-06e9f6733667'', N''international'', N''club'', N''Kapfenberger SV'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''32784db3-d644-5c23-87eb-5d22606902e4'', N''international'', N''club'', N''LASK Linz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4f397a76-c8d4-51ac-8c83-c2a185b7b728'', N''international'', N''club'', N''SAK 1914'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ac029c0d-d8bb-5209-a6ae-e9d274d1a337'', N''international'', N''club'', N''SAK Klagenfurt'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c5f937d5-0bc8-5d74-bcd7-e1acab5a25de'', N''international'', N''club'', N''SC Admira Dornbirn'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''39d7a4e1-b781-5747-b15a-bf4600ae1d87'', N''international'', N''club'', N''SC Admira Gföhl'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0c50e10d-9c43-5b05-a231-a5a146b4d25d'', N''international'', N''club'', N''SC Kalsdorf'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''300cce06-4871-56de-8716-9ca4408bb864'', N''international'', N''club'', N''SC Korneuburg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c32b8f3-75c4-5386-b088-a2763fb03d4c'', N''international'', N''club'', N''SC Krems'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fcdbd88b-cf29-5a31-b054-3ecbe68fe701'', N''international'', N''club'', N''SC Neusiedl am See'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''42a3c4e1-3255-5a27-8d5e-2eba32c0592e'', N''international'', N''club'', N''SC Ostbahn XI'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6486a304-a45d-563c-b742-62deb2f27d9d'', N''international'', N''club'', N''SC Schwaz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a98ccb68-7ff6-5f76-8518-a959a3997db2'', N''international'', N''club'', N''SC Weiz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca842e8e-81d1-5062-bc98-55414a907247'', N''international'', N''club'', N''SC Wiener Neustadt'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4616c433-7b66-50d1-a97d-8271b117adbf'', N''international'', N''club'', N''SC-ESV Parndorf'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4fff5c3e-6177-569e-8da8-fe864cd9f21b'', N''international'', N''club'', N''SCR Altach'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0363097-8d82-5847-bacf-ad2ea16b9cf6'', N''international'', N''club'', N''SK Rapid Wien'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fd2b46b1-b6c4-5cec-a4a5-e210c577a32d'', N''international'', N''club'', N''SK Sturm Graz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d19cc97-7c2b-508c-a8ea-1c74a4ba0305'', N''international'', N''club'', N''SK Vorwärts Steyr'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e5de47ba-fb04-5de8-902b-311f12ec8320'', N''international'', N''club'', N''SKN St. Pölten'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e734fc77-82cd-5776-b583-798d87a87c90'', N''international'', N''club'', N''SKU Amstetten'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9af8e7fa-b743-5ff6-87fe-0cde4f7d6844'', N''international'', N''club'', N''SR Donaufeld'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''661d3844-e2c5-50a3-ac35-663b4c419251'', N''international'', N''club'', N''SV Dellach/Gail'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f8f3b9f8-d262-5c25-a528-81b5ce39a627'', N''international'', N''club'', N''SV Donau Wien'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''125cf7fd-9fe3-5bde-88c2-fee9b2f88f68'', N''international'', N''club'', N''SV Frauental'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''303c48f1-85f5-5114-891c-6df049973cfe'', N''international'', N''club'', N''SV Fügen'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''303f1f49-7654-5ce9-811b-5b882632172c'', N''international'', N''club'', N''SV Gloggnitz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''95301437-1eaa-52ad-8a53-c2b1e9112458'', N''international'', N''club'', N''SV Grödig'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16509b10-a9a1-5277-8ed3-1635a1d83b78'', N''international'', N''club'', N''SV Haitzendorf'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''633549a0-b247-5b0d-9d5f-5dceb98be1ba'', N''international'', N''club'', N''SV Horn'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a7c48c9-0f0c-57d3-b509-af3069642f24'', N''international'', N''club'', N''SV Innsbruck'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d8cc5a5-d71f-5816-8471-fed02f8c629b'', N''international'', N''club'', N''SV Lafnitz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''be37d043-b13b-5ebd-abb3-36c23f48cf38'', N''international'', N''club'', N''SV Leobendorf'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''065373f8-3b9e-591b-a9da-c931391694fd'', N''international'', N''club'', N''SV Mattersburg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9eb1ff8e-8a2c-52e2-a41e-28249d3a5385'', N''international'', N''club'', N''SV Oberwart'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a6b88faa-8026-5328-8130-8eebb611e86d'', N''international'', N''club'', N''SV Ried'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0ce11da7-9036-5acc-897f-fc6f5abd4838'', N''international'', N''club'', N''SV Schwechat'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ed28f617-4f27-55e8-84f0-25d415bc0ad9'', N''international'', N''club'', N''SV Stegersbach'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''844019f2-bcd6-5f26-81cd-cfff2fe60100'', N''international'', N''club'', N''SV Stripfing'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c64bad45-1aef-5370-800e-4200966cf3a4'', N''international'', N''club'', N''SV Wienerberg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''082699cf-4f57-50f7-bf2a-5c79a339e158'', N''international'', N''club'', N''SV Zwentendorf'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1aadce2b-e0df-5624-97f9-4bf3178aaf2b'', N''international'', N''club'', N''SW Bregenz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''74e26ab7-6501-55c1-a8a7-ea108a614145'', N''international'', N''club'', N''TSV Hartberg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''953037c6-8464-5bca-9316-b1da5579010c'', N''international'', N''club'', N''TSV St. Johann'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73bb3768-db3e-583a-af37-6c624cc62ed8'', N''international'', N''club'', N''TuS Bad Gleichenberg'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f65e80ee-4126-5fe4-89d5-7c0d048a2939'', N''international'', N''club'', N''TWL Elektra'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7d1fb21e-0c5b-527a-92eb-974662538ca4'', N''international'', N''club'', N''Union Edelweiß Linz'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b7a8ed29-0cc6-558c-86c2-dffeac254260'', N''international'', N''club'', N''Union Gurten'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''11d21eb2-745d-5f16-90d7-4075078f7911'', N''international'', N''club'', N''Union Innsbruck'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc34ee32-d29f-5e30-81ca-a23e273c6b3e'', N''international'', N''club'', N''Union St. Florian'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''49793588-aad3-5ea1-b6a3-0ddbb783f807'', N''international'', N''club'', N''Union Vöcklamarkt'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ea08c3d7-3390-5267-97ad-5f97ca0ff6f5'', N''international'', N''club'', N''USC Altenwörth'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''254e48f9-cd7c-5833-8f5d-8783a11108e4'', N''international'', N''club'', N''USC Grafenwörth'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''643c1d7e-34b6-546f-84f0-424d58fba2d0'', N''international'', N''club'', N''USC Kirchberg/W.'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''840d1117-b0ab-5901-8b0f-cef9d5c72ca9'', N''international'', N''club'', N''USV Allerheiligen'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc419115-cfe6-568d-ba24-722d1f602a85'', N''international'', N''club'', N''USV Langenlois'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5704101b-48d7-5f54-9859-b392af5b2392'', N''international'', N''club'', N''USV St. Anna'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e5de8bac-c5cc-5e9a-938c-7ac49926b695'', N''international'', N''club'', N''VfB Mödling (1911-1977)'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''56c21e96-df7a-5069-9cbf-3f9c1d70209c'', N''international'', N''club'', N''Villacher SV'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b8c5612-a924-5957-a739-994b543eca35'', N''international'', N''club'', N''VSE St. Pölten (1920-1998)'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''664e4394-117c-5285-935f-54beccf18aa4'', N''international'', N''club'', N''VST Völkermarkt'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70382a73-4693-5c95-aa5f-2fc08dbc3f8d'', N''international'', N''club'', N''Wiener Sport-Club'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b1b3ea16-0776-58ff-8661-7b2db407ee98'', N''international'', N''club'', N''Wiener Viktoria'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4f95bdac-1399-59cb-a41a-0b3f88d14328'', N''international'', N''club'', N''Wolfsberger AC'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9bd25d89-d8f4-521c-bbf7-e3c5b2dff035'', N''international'', N''club'', N''WSC Hertha Wels'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa8840e6-921b-5473-a953-369d62c25836'', N''international'', N''club'', N''WSG Tirol'', N''Austria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''583fdd83-aec2-5631-bd67-42add6efd0fa'', N''international'', N''club'', N''Araz FK Naxçıvan'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e797edea-eb66-526a-ac66-e94e4144f261'', N''international'', N''national_team'', N''Azerbaijan'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''cd4c8482-2200-543e-8ff6-752e1acc0cbd'', N''international'', N''club'', N''Bakı FK'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''348a2f32-e3e1-502a-8bf5-6611823767ab'', N''international'', N''club'', N''FK MKT Araz'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''afaabf47-d093-5d0d-8a26-90734232bb6f'', N''international'', N''club'', N''FK Shafa Baku (1997-2005)'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb53bf8c-a3ca-5d74-92c7-1a0eb893f7d2'', N''international'', N''club'', N''FK Şamaxı'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7c6e6d29-2369-5edf-824d-07493d2b4c4d'', N''international'', N''club'', N''FK Şämkir (1954-2017)'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b935004f-6851-5f0d-8e70-806d31e866d8'', N''international'', N''club'', N''İnter Bakı PİK'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3cadee9-1f3b-5565-80c4-c4fbc4253573'', N''international'', N''club'', N''Karvan FK (2004-2014)'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fb02da8e-984c-5ed0-8bda-57cebf379264'', N''international'', N''club'', N''Khazri Buzovna (1994-1998)'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3101bad-bede-5226-8b71-552d5acaec42'', N''international'', N''club'', N''Käpäz PFK'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0f5bd127-c41f-55b5-8f51-40faa5f792a9'', N''international'', N''club'', N''Neftçi PFK'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''90a8f850-9d01-5625-bfaa-69cc6f8aa8a2'', N''international'', N''club'', N''PFK Turan Tovuz'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''510c4b89-36e9-5698-958a-162cf2d36909'', N''international'', N''club'', N''Simurq PFK (2005-2015)'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b42c3ea0-c5d5-5a13-a19b-1e937262c924'', N''international'', N''club'', N''Zirä FK'', N''Azerbaijan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c18a2284-e81d-537b-8b01-99b6c4d3a749'', N''international'', N''national_team'', N''Bahamas'', N''Bahamas'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b640d9b2-b368-5dde-8a17-dcc1bb3f4a65'', N''international'', N''national_team'', N''Bahrain'', N''Bahrain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ef1d0469-b3c0-573f-8f05-84452efe4565'', N''international'', N''national_team'', N''Bangladesh'', N''Bangladesh'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f2104b5c-e31d-5beb-a60e-652c708fba74'', N''international'', N''national_team'', N''Barbados'', N''Barbados'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b9d1f21a-d8b6-55af-93db-ef5b63ef505d'', N''international'', N''national_team'', N''Belarus'', N''Belarus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7dda6c57-0138-56a0-a779-fb6f95a57612'', N''international'', N''club'', N''FC Arsenal Dzerzhinsk'', N''Belarus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c3264c0f-fb5e-5eed-ad28-3d9df01952df'', N''international'', N''club'', N''FC BATE Borisov'', N''Belarus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''267e0391-a5ca-54d4-b4bd-e67816afde2e'', N''international'', N''club'', N''FC Belshina Bobruisk'', N''Belarus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2725ee72-b5b0-5bd2-9b1c-8f725ad4abf8'', N''international'', N''club'', N''FC Smorgon'', N''Belarus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d1444d1e-7ae4-5af6-a3b9-d32146ecd150'', N''international'', N''club'', N''FC Torpedo Zhodino'', N''Belarus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18094af8-dc7d-5e2a-860c-c74ce87a8aaa'', N''international'', N''club'', N''AFC Tubize'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cbfc5e2f-e435-5097-b990-203097ca8f2f'', N''international'', N''club'', N''Beerschot VAC (1899-1999)'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e3a0c3f-b235-50d1-b4c1-5c4323587bb2'', N''international'', N''national_team'', N''Belgium'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5c79619-834d-55e8-b118-6da98bed0146'', N''international'', N''club'', N''Cercle Brugge'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5aac7708-9a07-5326-a031-3432db439bef'', N''international'', N''club'', N''Club Brugge'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''65d6b3a1-b9c1-5751-ad12-c65cf95fc9ca'', N''international'', N''club'', N''Excelsior Virton'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f384ad04-f35d-51c4-b68b-476e85a1eab5'', N''international'', N''club'', N''FCV Dender EH'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''daad2015-a2fd-5b15-b183-a12523167b14'', N''international'', N''club'', N''Germinal Beerschot (1920-2013)'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''483bfbcb-cbd7-5e0c-887e-eb06507add20'', N''international'', N''club'', N''K Heusden-Zolder'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b5622eb-bb1a-5fad-970c-7a07440e920d'', N''international'', N''club'', N''K Lierse SK'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''29f1e327-e3bb-54d0-b2c7-11a2893ee74f'', N''international'', N''club'', N''K. Beerschot VA'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5ba2a350-71f3-51b4-85cf-eddd6bc52324'', N''international'', N''club'', N''KAA Gent'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8ec658c6-0a88-5812-819d-b58d221a8a5d'', N''international'', N''club'', N''KAS Eupen'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1b093e6c-401d-58e2-bc79-7b9d6e3ec6c6'', N''international'', N''club'', N''KFC Lommel SK'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e1a9f8d7-56e2-5033-917a-8721917890ae'', N''international'', N''club'', N''KFC Verbroedering Geel'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f18731c0-3212-5db8-85fa-a84eeaea75d2'', N''international'', N''club'', N''KMSK Deinze'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''473e1597-8765-5953-b802-13749404674a'', N''international'', N''club'', N''KRC Genk'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''425818d9-f4ce-57bd-902f-b8af9d8e3bfb'', N''international'', N''club'', N''KRC Harelbeke'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''53ee6d1d-93a5-56de-b7e8-adbd2ab2e580'', N''international'', N''club'', N''KSC Lokeren OV'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''e1ea8da5-e66c-5198-bfb4-934627136cdf'', N''international'', N''club'', N''KSK Beveren'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5e1f6430-e91b-50be-bbdd-6beb4ae9bd69'', N''international'', N''club'', N''KSV Roeselare'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cfd056ba-4d4d-52ab-aa23-c6bb73a4e502'', N''international'', N''club'', N''KSV Waregem (1925-2001)'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b2092fc1-5bad-5162-8fb0-210fd543e2ef'', N''international'', N''club'', N''KV Kortrijk'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0f577945-1972-5587-83b9-a10c8e8a8acc'', N''international'', N''club'', N''KV Mechelen'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''adcfd168-17ca-5b65-96e7-6996fcccd551'', N''international'', N''club'', N''KV Oostende'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dccf6fab-579e-5e30-a608-ec871525be09'', N''international'', N''club'', N''KVC Westerlo'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''943b1b5f-db11-58e3-afc5-c600b8e97f5b'', N''international'', N''club'', N''Lommel United'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19921923-e212-56f7-bb06-9a4e2efe2bc2'', N''international'', N''club'', N''Oud-Heverlee Leuven'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01140302-32ca-5bbb-830c-9d6d80145fa8'', N''international'', N''club'', N''Patro Eisden'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9dca64f8-9e04-5b41-86cd-747624de693e'', N''international'', N''club'', N''RAA Louviéroise'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f8322971-72c8-5822-a8d3-d6ca7a842efd'', N''international'', N''club'', N''RAEC Mons'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''395815b4-2719-5f17-ae04-b33862027113'', N''international'', N''club'', N''RFC Liège'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bbc72221-3b07-59e2-8040-fe229d01869c'', N''international'', N''club'', N''RFC Seraing'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ec7873dd-be78-509a-be64-b15befcc5d1f'', N''international'', N''club'', N''Royal Antwerp FC'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf0c1682-7e5f-5a96-9a9d-3da2719cce2d'', N''international'', N''club'', N''Royal Excel Mouscron'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8966e2fc-ea9a-5eba-9f49-af92b3ae4cd3'', N''international'', N''club'', N''RSC Anderlecht'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''59a32e85-f3c1-5377-a535-c2cae5f599ef'', N''international'', N''club'', N''RWD Molenbeek'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9818148e-2ab6-5eee-9d6c-c35e4f64d48f'', N''international'', N''club'', N''Saint-Gilloise'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''174bd608-3ae6-5d1a-b826-17fa0a991b7a'', N''international'', N''club'', N''SC Eendracht Aalst'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6d1c7d2b-82b2-5d5f-9db9-722fe77e8569'', N''international'', N''club'', N''Sint-Truidense VV'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8e13700d-b8e7-570a-9c4b-a22196474378'', N''international'', N''club'', N''Sporting Charleroi'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6f1c3a90-8603-5273-95a2-1a2fbf935017'', N''international'', N''club'', N''Standard Liège'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f1488714-ade4-5bcf-9689-af8b8f51e7f7'', N''international'', N''club'', N''SV Zulte Waregem'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c699832-5934-5977-9aa6-870aa9458b7f'', N''international'', N''club'', N''Waasland-Beveren'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''28ec8ea9-7891-545f-9f92-135c0daee0ee'', N''international'', N''club'', N''Waterschei Thor (1919-1988)'', N''Belgium'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0db51744-1115-5033-80cf-a256fa359471'', N''international'', N''national_team'', N''Belize'', N''Belize'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4375cbbc-5fef-5d36-8ce0-3bbd8333a8ef'', N''international'', N''national_team'', N''Benin'', N''Benin'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''371c68f6-e24b-5228-a3e5-f4053b2bc287'', N''international'', N''national_team'', N''Bermuda'', N''Bermuda'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8fb4b63c-6f47-5f83-97c9-ec7acfe620f7'', N''international'', N''national_team'', N''Bhutan'', N''Bhutan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf5cc636-6a1d-5de3-97ae-5be3db3004a1'', N''international'', N''national_team'', N''Bolivia'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c6258efd-9843-5031-9a33-6d624685c47d'', N''international'', N''club'', N''CD Jorge Wilstermann'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9e824327-7805-552f-99e6-270dc1cb1536'', N''international'', N''club'', N''Club Always Ready'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c55c13e9-3738-59b5-a99c-b429a5a36dd6'', N''international'', N''club'', N''Club Aurora'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''48dae087-b3ea-5908-872e-8f5427040839'', N''international'', N''club'', N''Club Blooming'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c4de2371-32b4-54d2-b2b7-98bfc585137a'', N''international'', N''club'', N''Club Bolívar'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2e37916c-f4e7-511d-8f40-d4bf589e9a8a'', N''international'', N''club'', N''Club Deportivo Guabirá'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''63ad60ad-f9d7-5329-a2d0-6c72b6ee3a15'', N''international'', N''club'', N''Club Deportivo Oriente Petrolero'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b676298b-e273-5b60-bc25-dcaa8a20c7f0'', N''international'', N''club'', N''Club Deportivo San José'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''925ef20f-d64c-507c-9071-c898dcdbe0b9'', N''international'', N''club'', N''Club Destroyers'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''009684d8-a6cb-55b8-8e65-d8784ac85959'', N''international'', N''club'', N''GV San José'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b674ee7c-a0a3-5caf-ad7d-ab0f89573b81'', N''international'', N''club'', N''Independiente Petrolero'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''ee3a39ad-d608-5a42-ba6a-4dfea634b5ad'', N''international'', N''club'', N''La Paz FC (1989-2013)'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4e30a0d5-6323-5c4a-bda6-2197c05481e2'', N''international'', N''club'', N''Nacional Potosí'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4e25c093-b45b-5192-9828-360a76789826'', N''international'', N''club'', N''Palmaflor del Trópico'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0fd92724-0350-5539-b36e-d86eb930fe5b'', N''international'', N''club'', N''Petrolero del Chaco'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''790fca07-5b0c-551f-a8fd-64bb4f327fa1'', N''international'', N''club'', N''Real Potosí'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5564b5a9-7f64-5acd-83d1-f81f71ddeeff'', N''international'', N''club'', N''Real Santa Cruz'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a53984c5-1170-59c1-bcc7-9892c4e4bdf9'', N''international'', N''club'', N''Real Tomayapo'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''400daa6e-2e42-53cb-b4f4-47806c6b15f8'', N''international'', N''club'', N''Royal Pari FC'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c9dc62d-28f8-5e53-a550-be35d389059c'', N''international'', N''club'', N''San Antonio Bulo Bulo'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a6db78f-2642-5eb6-8686-dac064fa89d8'', N''international'', N''club'', N''Sport Boys Warnes'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f19fd30-d22a-5931-ad71-20598d598ff9'', N''international'', N''club'', N''The Strongest'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''57365173-7a26-5dea-8d67-054c409de837'', N''international'', N''club'', N''Universitario de Sucre'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70149220-9d80-5955-8afd-72aa3d45f25b'', N''international'', N''club'', N''Universitario de Vinto'', N''Bolivia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''41ecab74-d136-5f91-acb7-b1ef4e409b83'', N''international'', N''club'', N''FK Budućnost Banovići'', N''Bosnia N Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3885bdcc-3566-5b8e-80cc-5a3db8bb19e9'', N''international'', N''club'', N''FK Leotar'', N''Bosnia N Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f4eb20fc-a061-518d-8a02-56b2b0279457'', N''international'', N''club'', N''FK Tuzla City'', N''Bosnia N Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4dcef9f9-00b0-5558-9bea-b8a0942ff845'', N''international'', N''club'', N''HNK Orašje'', N''Bosnia N Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf44db6f-219f-537c-ada8-7467bce37ea3'', N''international'', N''club'', N''HŠK Zrinjski'', N''Bosnia N Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''107b4ef1-943a-5587-b4bf-8997877f5d5f'', N''international'', N''club'', N''NK Brotnjo'', N''Bosnia N Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''be133b69-2cfa-57cd-a8ea-f90be2100d80'', N''international'', N''club'', N''NK Žepče (1919-2010)'', N''Bosnia N Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3686abfa-5156-5992-a7dc-61ad6e734741'', N''international'', N''club'', N''Velež Mostar'', N''Bosnia N Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''22ead374-2c75-50ab-ab14-fe9297f44a53'', N''international'', N''national_team'', N''Bosnia and Herzegovina'', N''Bosnia and Herzegovina'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ef679a42-3628-5c2d-87a7-96f3a58200e2'', N''international'', N''national_team'', N''Botswana'', N''Botswana'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b7397a7c-b656-511c-a1b6-cb3f897e185e'', N''international'', N''club'', N''ABC FC RN'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''81aa1a89-0b28-5a1d-9ca9-680ddcc725e2'', N''international'', N''club'', N''AD São Caetano'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6f86f708-7e1b-56f7-b213-7914b426a02d'', N''international'', N''club'', N''Amazonas FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4f2bfb5e-83ff-5441-a0bd-25ca5ae52c95'', N''international'', N''club'', N''America RJ'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4054e71d-a13c-52d0-80ea-dc54cc8fa352'', N''international'', N''club'', N''América de Natal'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''34a62e7d-6c47-5ee6-bcb7-d36b0ddfe47b'', N''international'', N''club'', N''América MG'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''58e9151b-7783-543f-baa8-82d967300d6d'', N''international'', N''club'', N''Atlético GO'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d8752c4b-d73a-523d-bace-674c909da114'', N''international'', N''club'', N''Atlético MG'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''89910e2c-8931-5502-a283-3fd79553fec3'', N''international'', N''club'', N''Atlético PR'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ebf8b4a9-4fbb-554f-9d61-09b8e1726270'', N''international'', N''club'', N''Avaí FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bae939d9-a864-5c30-a93a-6000ad5f36ba'', N''international'', N''club'', N''Betim FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''60091b49-3d97-5f97-8eea-67447834229f'', N''international'', N''club'', N''Botafogo RJ'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c9d02426-2c3e-56b2-a57f-91c1aca6b96a'', N''international'', N''club'', N''Botafogo SP'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1ee29576-1837-594c-ba0e-b60dc7ebbf66'', N''international'', N''club'', N''Brasil RS'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a03ccb59-3fc6-5690-a244-e777d29f3a1b'', N''international'', N''club'', N''Brasiliense FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''622b850e-1606-5ecf-918f-14de39b7ff3e'', N''international'', N''club'', N''Brasília FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ea2a99f5-45b6-5420-838d-3e83732bd49a'', N''international'', N''national_team'', N''Brazil'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''00bfd96b-56f1-5621-949b-d59483288c3f'', N''international'', N''club'', N''Brusque FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0c261a05-11e3-53b5-9eb2-6000af5831d1'', N''international'', N''club'', N''CA Bragantino (1928-2019)'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''ae618209-35af-5b2e-9875-ed6fb60d9fc9'', N''international'', N''club'', N''Ceára SC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c3be43e-de28-5abe-a0f0-30b2d6b42901'', N''international'', N''club'', N''Chapecoense'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d6ea9fd8-2830-553e-9a43-ca179e12f267'', N''international'', N''club'', N''Clube do Remo'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72473cd1-e83f-5cf6-9803-af41565d4057'', N''international'', N''club'', N''Corinthians SP'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5780fb0-9856-53ec-9628-b28cef507218'', N''international'', N''club'', N''Coritiba PR'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3af237b5-0e90-5515-a3b6-22bf7d5d82fd'', N''international'', N''club'', N''CR Vasco da Gama'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7ea1fd1b-f69c-5378-9b8b-c5db4e778c3e'', N''international'', N''club'', N''CRB AL'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2fe7222e-331c-5110-ae18-99a5c74ae1bb'', N''international'', N''club'', N''Criciúma EC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9185e2de-c37e-50a3-aa47-20ed0fe57e8d'', N''international'', N''club'', N''Cruzeiro MG'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c76ba3ff-5ac4-5290-a1c3-03821e17ddd2'', N''international'', N''club'', N''CS Alagoano'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''90a8c500-1ca8-5918-8041-64d78c2ce88a'', N''international'', N''club'', N''Cuiabá'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b1e5a19-48ed-5cf0-a66e-42f9516d4a5b'', N''international'', N''club'', N''Desportiva Ferroviária'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''29ce2b93-1395-539f-b9bd-d9dbc89d1885'', N''international'', N''club'', N''EC Bahia'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3018930a-3875-5454-94c4-21f10a7927ef'', N''international'', N''club'', N''EC Vitória'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ea0ad0b6-ef9c-5ea6-a8a6-db8e00b43250'', N''international'', N''club'', N''Esporte Clube Juventude'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d8ee4c92-eda8-5775-8b8f-8dc3e960797b'', N''international'', N''club'', N''Figueirense'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a8ba92d-bd9c-591d-b330-b2f5b83e55f3'', N''international'', N''club'', N''Flamengo RJ'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2fe1dcc9-3928-5e42-9e21-2e9bacc2f9d5'', N''international'', N''club'', N''Fluminense RJ'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b490e9b-07a9-5155-9b26-cbaaef8c260b'', N''international'', N''club'', N''Fortaleza EC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''99cfbfd1-a15a-5ddb-a1fb-b84e64d9d18b'', N''international'', N''club'', N''Goiás EC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72765c9d-e4a0-5229-9e42-9c5a51a70147'', N''international'', N''club'', N''Grêmio Barueri'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7eae1a46-c4e0-50fa-a162-ed6209fbe9fa'', N''international'', N''club'', N''Grêmio Novorizontino'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5dc0e738-7461-52cb-b1ce-31d5bc84e2cb'', N''international'', N''club'', N''Grêmio RS'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7b02306e-e740-5787-8805-2007bb32a98f'', N''international'', N''club'', N''Guarani FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2e2e2f45-ba85-54b9-9b0e-31c33f986b88'', N''international'', N''club'', N''Internacional Porto Alegre'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''79e4bb6d-ab79-5dbe-8dba-928c6e4180fd'', N''international'', N''club'', N''Ipatinga Futebol Clube'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e62d2548-5613-5c90-9b2c-0b6aadb39e3b'', N''international'', N''club'', N''Ituano FC SP'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf5aa21e-958f-5e72-9c3d-c70220aa09e8'', N''international'', N''club'', N''Joinville EC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8a5ccfd-d801-56b2-ae68-ba831eb6b554'', N''international'', N''club'', N''Londrina EC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''61d96d2b-f031-512e-8e4f-a8ae7898c2d1'', N''international'', N''club'', N''Luverdense EC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''47b94d4a-760e-5914-8688-5f647b53763c'', N''international'', N''club'', N''Mirassol FC SP'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6eb5e46e-e1bb-5ec6-8bb4-10a69da0a9af'', N''international'', N''club'', N''Náutico PE'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3a939193-de7f-5069-a790-bebf880ffa2e'', N''international'', N''club'', N''Oeste SP'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19f141f6-4e66-5891-9a69-3dcc098f425c'', N''international'', N''club'', N''Operário Ferroviário'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3e65e098-337c-5ce1-a4a3-57ae8e61b633'', N''international'', N''club'', N''Palmeiras SP'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e3364cc-6539-5301-bf8f-5455233b07d6'', N''international'', N''club'', N''Paraná Clube'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''15a92b72-1eb7-5560-a34e-1481784c75f5'', N''international'', N''club'', N''Paysandu SC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0a368ad3-19e5-50c2-931a-f5951d459fc6'', N''international'', N''club'', N''Ponte Preta'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3cfaf1ff-764c-56bc-bd90-9dfc720d2baf'', N''international'', N''club'', N''Portuguesa'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''beb5df87-c6dd-544c-9735-94274e365ff4'', N''international'', N''club'', N''RB Bragantino'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e80746c2-a7b9-5b35-bada-0f5463e92d99'', N''international'', N''club'', N''RB Brasil'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''576be114-ade3-5e3b-b8f1-c70c4c39b135'', N''international'', N''club'', N''Sampaio Corrêa FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''f7702b1d-f6b8-5fa7-bcac-85b9ad54f875'', N''international'', N''club'', N''Santa Cruz'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2280c336-af62-52f9-bc8d-3c1dae6156ae'', N''international'', N''club'', N''Santo André'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b65a8a31-1736-5eae-9963-991bf496061e'', N''international'', N''club'', N''Santos SP'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e56a8063-636d-5f0a-90a5-996c716f54e1'', N''international'', N''club'', N''Sociedade Esportiva do Gama'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5589bb9-e12c-5533-9fc1-f13ece72bc4f'', N''international'', N''club'', N''Sousa EC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5595d5dd-375f-5ff6-ad6f-4962b53bc428'', N''international'', N''club'', N''Sport Recife'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2dc372a2-8cf7-580a-a93f-e69a060fbbe7'', N''international'', N''club'', N''São Bento'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a3fde943-5b4e-52b1-93b5-07d8952497fb'', N''international'', N''club'', N''São José'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c42fbaa1-723a-502a-a061-b7fa9f0b049c'', N''international'', N''club'', N''São Paulo FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4d8a5c69-1d48-5e95-ac3c-6cca913c42a2'', N''international'', N''club'', N''Tombense FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a226a9bb-0940-5b5c-abee-a15f08555e02'', N''international'', N''club'', N''Tupi MG'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''af252ace-eaa3-5604-914c-dd9b7a673b81'', N''international'', N''club'', N''União São João'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0a94c731-7edb-5723-aa1a-15721c4ab0a0'', N''international'', N''club'', N''Vila Nova GO'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a19863ca-67bb-5355-b666-b7d9953c19c0'', N''international'', N''club'', N''Ypiranga FC'', N''Brazil'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b71473d-7568-5353-9ca5-44d82d42fc74'', N''international'', N''national_team'', N''British Virgin Islands'', N''British Virgin Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''34af393b-2a8d-5713-8206-881fa1b9aff6'', N''international'', N''national_team'', N''Brunei'', N''Brunei'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3cfa7986-ab0b-5942-bde8-7e77ddea3a9d'', N''international'', N''national_team'', N''Bulgaria'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8e67bba0-6e0f-52e0-af77-dcdbcec91317'', N''international'', N''club'', N''FC Arda Kardzhali'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9f74e2d4-c734-5e00-a54c-889222f8d36d'', N''international'', N''club'', N''FC Dunav Ruse'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aca8932f-d010-5205-bc70-7ceba1240b95'', N''international'', N''club'', N''FC Hebar Pazardzhik'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0fee7770-f534-5467-b9cb-944f00bb02c1'', N''international'', N''club'', N''FC Krumovgrad'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f819389-674d-519d-b926-a694b6e78bce'', N''international'', N''club'', N''FC Pirin Blagoevgrad'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c5c3e11b-10c8-58a1-8be7-2bd79698bd7a'', N''international'', N''club'', N''FC Septemvri Sofia'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c3d7377-b3c1-5509-be23-54ae4cbd7338'', N''international'', N''club'', N''FC Shumen 1929 (-2016)'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7c741f99-83f8-502b-8063-01f63ae19416'', N''international'', N''club'', N''FC Sliven (-2000)'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2458e7a3-e0a2-51cb-ab81-668e28d6effe'', N''international'', N''club'', N''FC Spartak Varna'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''afee3d4d-fe67-52ba-8428-b4fc4bd05c05'', N''international'', N''club'', N''Neftochimik Burgas'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c12baea3-3d79-56ad-93da-9e48bf44f2d1'', N''international'', N''club'', N''OFC Sliven 2000'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''955e0a1d-7737-5c25-9782-f9f714020e28'', N''international'', N''club'', N''PFC Akademik Sofia'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''90d08a12-4ff4-5864-98ff-f2fc4169db5e'', N''international'', N''club'', N''PFC Beroe Stara Zagora'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a90441bd-d636-542a-8b1e-6a52707969c7'', N''international'', N''club'', N''PFC Botev Plovdiv'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8dcfc0d9-f91c-5af6-842a-46d3f4c547a5'', N''international'', N''club'', N''PFC Cherno More Varna'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d34c2f7d-1f12-5583-adc3-01949d078bf7'', N''international'', N''club'', N''PFC CSKA Sofia'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d24419ee-626d-5dde-98d6-5d054209fce7'', N''international'', N''club'', N''PFC Levski Sofia'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e34e76ca-24ca-5dbe-bb08-5e41a01f807a'', N''international'', N''club'', N''PFC Litex Lovech'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7c9ed9d4-247a-548e-85b0-efce87f7c478'', N''international'', N''club'', N''PFC Lokomotiv Plovdiv'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''52661f21-d3a7-5b10-a288-fbf3bf4ce6b3'', N''international'', N''club'', N''PFC Lokomotiv Sofia'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''81ee2dbb-1f15-5626-9b28-44ebc3cb6cd2'', N''international'', N''club'', N''PFC Lokomotiv Stara Zagora (1934-2009)'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit))');
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] OFF;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] ON;
    EXEC(N'INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''05fd481a-051e-5f97-95b4-f0b731e88f1d'', N''international'', N''club'', N''PFC Ludogorets Razgrad'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0dfbf714-ba28-5963-9d68-65b433857c63'', N''international'', N''club'', N''PFC Marek Dupnitsa'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5da60b32-436b-52ec-ab98-ebd8a3faaff0'', N''international'', N''club'', N''PFC Montana'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''654b795c-012b-5172-805b-7194a03f565c'', N''international'', N''club'', N''PFC Slavia Sofia'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a1af45a1-58c6-58f9-ba14-65164dbc3a54'', N''international'', N''club'', N''POFC Botev Vratsa'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''79be8b7c-4be1-5826-bf79-7f0d45ad6de2'', N''international'', N''club'', N''SFC Etar Veliko Tarnovo'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b80e8fd7-2c6c-56da-8eb8-cd25a3dfeae5'', N''international'', N''club'', N''Spartak Plovdiv'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dac8ebda-2682-5731-b660-19e0e74079e0'', N''international'', N''club'', N''Tsarsko Selo Sofia'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e7d2dd86-148b-54fb-8216-261637605f46'', N''international'', N''club'', N''Vitosha Bistritsa'', N''Bulgaria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5be7d418-d4e5-5fda-94fc-216781930e2c'', N''international'', N''national_team'', N''Burkina Faso'', N''Burkina Faso'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5f7263f-f11b-578c-ab6f-5e73e7fd582d'', N''international'', N''national_team'', N''Burundi'', N''Burundi'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9172238d-594a-5cd7-997f-e9e59d0cb73b'', N''international'', N''national_team'', N''Cambodia'', N''Cambodia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3a2da694-1306-57fe-908f-6a24513549c9'', N''international'', N''national_team'', N''Cameroon'', N''Cameroon'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d8bc4fdd-e344-5ca1-aabb-2550f21713ba'', N''international'', N''national_team'', N''Canada'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f0495675-4775-506b-8a1b-34b39467d5b2'', N''international'', N''club'', N''Cavalry FC'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''51993af0-3c11-5da5-83c6-132beca79ccd'', N''international'', N''club'', N''CF Montréal'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9743fe8f-02bc-5fbe-982c-3b48dfbd873f'', N''international'', N''club'', N''FC Edmonton'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01b0d6f5-0ecf-5db5-80e4-12de547f9365'', N''international'', N''club'', N''Forge FC'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''92a605b4-6648-5c29-9e8b-5ba9855a7483'', N''international'', N''club'', N''HFX Wanderers'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1b8e6f5a-f007-5fca-9125-27201d758058'', N''international'', N''club'', N''Pacific FC'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a87ab72-a27a-5cd6-a428-d5bbf737c114'', N''international'', N''club'', N''Toronto FC'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0844992c-d499-5b27-bb00-62d3f1aace2e'', N''international'', N''club'', N''Valour FC'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9bd79ee3-98a7-5e79-a6eb-41f51e7f444e'', N''international'', N''club'', N''Vancouver Whitecaps FC'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cdd91b89-855a-55e0-a982-213cd390c693'', N''international'', N''club'', N''York9 FC'', N''Canada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a0ec033-70c6-51cb-b96c-a87f72c5d5b5'', N''international'', N''national_team'', N''Cape Verde'', N''Cape Verde'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5626a96d-9a6d-5bfd-b24b-449524e36d27'', N''international'', N''national_team'', N''Cayman Islands'', N''Cayman Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5c19987-29af-58fe-9ffe-4b95bef31917'', N''international'', N''national_team'', N''Central African Republic'', N''Central African Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0097c497-2ef8-556d-b644-27d4ed301be4'', N''international'', N''national_team'', N''Chad'', N''Chad'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9df07aa1-6674-570e-b868-db2095739b15'', N''international'', N''club'', N''Audax Italiano'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca358539-bdfb-5fee-8910-3455458a3cb9'', N''international'', N''club'', N''CD Antofagasta'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a9ef8b60-9e2c-5103-b1fb-ecce9e1fdab0'', N''international'', N''club'', N''CD Cobresal'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2f74b906-0523-56e0-bd2a-5feaeafbc121'', N''international'', N''club'', N''CD Huachipato'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''edb3ad95-e436-5b30-83fa-7b14b49a80f4'', N''international'', N''club'', N''CD Magallanes'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bbf9c58c-8461-5191-9653-b3de19fa2b13'', N''international'', N''club'', N''CD Palestino'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''505b956b-ca8d-5949-8b10-b3f856fd75eb'', N''international'', N''club'', N''CD Universidad de Concepción'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ceb20862-079c-5f4d-b824-ea1654eaade6'', N''international'', N''club'', N''CD Ñublense'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a4aedfaf-ab71-51df-89f5-2b3dcd477940'', N''international'', N''national_team'', N''Chile'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ded1fb6b-ac9c-5458-b52a-d66bd91f5ad7'', N''international'', N''club'', N''Colo-Colo'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70987623-9881-589d-aba4-efe2c641b657'', N''international'', N''club'', N''Coquimbo Unido'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ccd17511-bf8c-5472-8008-a90a8bd08d40'', N''international'', N''club'', N''Curicó Unido'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''85683da2-d10c-5653-8879-7cd6518acbea'', N''international'', N''club'', N''Deportes Iquique'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca9b4a65-12df-519d-894b-98b4435483ef'', N''international'', N''club'', N''Deportes La Serena'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''a1d769be-2162-5045-b6b2-5b78108376f8'', N''international'', N''club'', N''Deportes Melipilla'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5ee199e2-717c-5908-8061-602bb06ab295'', N''international'', N''club'', N''Deportes Vallenar'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''86ee68d3-99e5-5c45-b84f-42073ea47432'', N''international'', N''club'', N''Everton de Viña del Mar'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''87aea614-e372-54cc-8c68-1f29b6635b27'', N''international'', N''club'', N''O''''Higgins FC'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e720d5dd-1c5f-5532-aacb-803b6475af64'', N''international'', N''club'', N''Santiago Wanderers'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''057bef67-7db1-5e5b-a7cd-401df0652d1a'', N''international'', N''club'', N''Universidad Católica'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8235ca11-4831-51da-8757-43431bbcc50b'', N''international'', N''club'', N''Universidad de Chile'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''375ee496-e2bc-59ce-a0f0-ae0975cc3a58'', N''international'', N''club'', N''Unión Española'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a596205-0a2f-5463-ae9b-acdaa3d8ae3d'', N''international'', N''club'', N''Unión La Calera'', N''Chile'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b311a0f-a777-51cc-a0b6-1a22722302d4'', N''international'', N''club'', N''Beijing Renhe'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a3d4d0d5-68f1-55d7-ad93-8de34baf3e65'', N''international'', N''club'', N''Beijing Sinobo Guoan'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dd6126db-aff7-53c8-ad60-6e5204886e7a'', N''international'', N''club'', N''Cangzhou Mighty'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a7b9ba3a-3fd0-5c2d-8c25-0e6382add3c2'', N''international'', N''club'', N''Changchun Yatai'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf3a9af9-7c49-5a2b-8c08-4b783c1cba9b'', N''international'', N''club'', N''Chengdu Rongcheng'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18844a4f-3908-592c-a0dc-461422eda670'', N''international'', N''national_team'', N''China'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dfa986bd-261e-5716-a5f0-dc3218409107'', N''international'', N''club'', N''Chongqing Dangdai Lifan'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9f9b8d1e-6be8-568b-9982-0fe1e3e49508'', N''international'', N''club'', N''Dalian Pro (2009-2024)'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ad6ed9b0-59ce-570f-8d24-5980a1c74caf'', N''international'', N''club'', N''Guangzhou City FC (2011-2023)'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d96da7c-0b6a-5012-9324-e2993f38cc17'', N''international'', N''club'', N''Guangzhou FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c751d106-6b84-5fd0-af20-56357dcb7d6a'', N''international'', N''club'', N''Guizhou Hengfeng'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fccb2ea1-b727-57ae-99de-22f0f4270381'', N''international'', N''club'', N''Hebei China Fortune'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a68db050-2832-5fc4-9c49-65a04c8c89e8'', N''international'', N''club'', N''Henan Jianye'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ef7f589e-432a-5c3a-abbe-187671f70cd0'', N''international'', N''club'', N''Jiangsu Suning'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c6166563-2c66-5ce4-857c-ac4c4bce595b'', N''international'', N''club'', N''Liaoning FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3242103b-96b3-5341-b2d7-eb2e25da8b12'', N''international'', N''club'', N''Meizhou Hakka FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fa37dd87-5366-51a1-88f2-9e7db3696338'', N''international'', N''club'', N''Nantong Zhiyun FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''df571383-5936-5403-965e-25c4318c1ae3'', N''international'', N''club'', N''Qingdao Huanghai FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1e05357a-0d42-5751-8b9e-05f47fe020ea'', N''international'', N''club'', N''Qingdao West Coast'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ee452c20-77bd-5b3e-907a-7c35b7dd434a'', N''international'', N''club'', N''Shandong Taishan'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4326c9ce-c4f7-56df-854f-d622be7e20ad'', N''international'', N''club'', N''Shanghai Greenland Shenhua'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3c71141e-f3c6-52d0-ba39-26af6c9cc91e'', N''international'', N''club'', N''Shanghai Port FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''79845ecb-84fd-583a-ab2e-c27a0daabf71'', N''international'', N''club'', N''Shanghai Shenxin'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e019c1d2-817e-53fe-8fcb-0608545e6a3a'', N''international'', N''club'', N''Shenzhen FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e760550d-2600-5c2c-9f99-236796f945f5'', N''international'', N''club'', N''Shijiazhuang Ever Bright'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''15dc0446-33e6-544a-a592-4f1940b30c3f'', N''international'', N''club'', N''Tianjin Tianhai (2006-2020)'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2a5ff5d-321f-5215-b183-0c0027b87df1'', N''international'', N''club'', N''Tianjin Tigers'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''08bc2274-8a87-5fff-974f-3c48cf881a0e'', N''international'', N''club'', N''Wuhan Three Towns'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dca07918-1692-5cc3-b866-d8f4f95236e3'', N''international'', N''club'', N''Wuhan Zall (2009-2023)'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d884605c-4e00-5ab7-9f6d-96936b0f8916'', N''international'', N''club'', N''Yanbian Funde'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2fa89de6-cca4-5961-a30e-5961b4cbc80c'', N''international'', N''club'', N''Zhejiang FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f9633dae-84e6-5b67-beae-c185a031857f'', N''international'', N''club'', N''Zhejiang Yiteng FC'', N''China'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9424cfb-938b-5106-8572-6392bd2bd727'', N''international'', N''club'', N''Alianza Petrolera FC (1990-2024)'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''c18ce95e-7c02-5bb3-bb35-1cf6e13a90b4'', N''international'', N''club'', N''Alianza Valledupar'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''516c9040-f4fa-5e01-bccf-1b14a179378e'', N''international'', N''club'', N''América de Cali'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2bd05b20-ac00-59ad-ae85-a7866bbdfe23'', N''international'', N''club'', N''Atlético Bucaramanga'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72ed94c0-546f-5b42-9488-506babdb5ad4'', N''international'', N''club'', N''Atlético FC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''79864a45-34d6-56be-b543-9dc8fbed6762'', N''international'', N''club'', N''Atlético Huila'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f8387c2-ef7c-51c4-ae59-cbb72df387ff'', N''international'', N''club'', N''Atlético Nacional'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0ec5fca9-bcef-5c4d-aae1-e40d2bd621b9'', N''international'', N''club'', N''Barranquilla FC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6efde0bc-ab29-57a0-a80f-74606a8730df'', N''international'', N''club'', N''Boca Juniors de Cali'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96619245-3bee-5459-a8b0-e1a4e22ce535'', N''international'', N''club'', N''Bogotá FC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c0d003bd-229a-59d9-9ae5-f2031db3b0fa'', N''international'', N''club'', N''Boyacá Chicó'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c6cdcc12-2849-5c81-974b-50bd45ffe067'', N''international'', N''national_team'', N''Colombia'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f0d244e3-5715-5163-9b62-6fa63db2807d'', N''international'', N''club'', N''Cúcuta Deportivo'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e404d84b-e01c-57e5-bdb4-763d12942f7c'', N''international'', N''club'', N''Deportes Quindío'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73ecdf30-1fff-5be5-b3fe-a989fe2ad6ec'', N''international'', N''club'', N''Deportes Tolima'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f6d9ff4d-efd2-5cf6-a744-358fd92f37b6'', N''international'', N''club'', N''Deportivo Cali'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d7c5f48a-0192-5be5-89b4-8316191f7ffd'', N''international'', N''club'', N''Deportivo Pasto'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b3d413c-995b-5a1d-b285-fbadd51ce70b'', N''international'', N''club'', N''Deportivo Pereira'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fda16818-384a-53bd-a34f-1445bdc8c1f2'', N''international'', N''club'', N''Envigado FC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b40eb97a-773d-589e-8e20-071f2d54532e'', N''international'', N''club'', N''Fortaleza FC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3fb9ba9-9e17-5a3d-a654-9e7abb507f27'', N''international'', N''club'', N''Independiente Medellín'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9cf2c592-b943-5fe0-b6da-e395af51491f'', N''international'', N''club'', N''Independiente Santa Fe'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''335665df-aead-591b-8d78-0cfac52487a0'', N''international'', N''club'', N''Internacional de Palmira'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''34418620-ab51-5efc-982d-8bc944db14f5'', N''international'', N''club'', N''Jaguares de Córdoba'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e1576d6-8ee8-59a0-a1d0-1b83bcbed0b6'', N''international'', N''club'', N''Junior de Barranquilla'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''af8df2ba-f40a-5c67-8489-9438a00e85ce'', N''international'', N''club'', N''La Equidad'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''87e2d3a8-c84d-5d1d-93fa-925527058f97'', N''international'', N''club'', N''Leones FC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''408f0082-c09b-5d99-9831-338be5fad3fb'', N''international'', N''club'', N''Llaneros FC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''beb6e0ee-dddf-5273-82e7-dfa94d914cbb'', N''international'', N''club'', N''Millonarios Bogotá'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1471fc6a-d085-54ad-a126-20f0e1edd15b'', N''international'', N''club'', N''Once Caldas'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ec63df9f-4edc-5379-b9a8-38eae0fa2e06'', N''international'', N''club'', N''Orsomarso SC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b68282a-2b48-50df-bac6-bb95d6af2bef'', N''international'', N''club'', N''Patriotas Boyacá'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de829207-9270-5b3d-b95e-676460d3627f'', N''international'', N''club'', N''Real Cartagena'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f7c217d7-fa61-56fb-90ba-64ff5be84e82'', N''international'', N''club'', N''Real Cundinamarca'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''39940dad-b7e7-56bb-b2cd-3be63868f4e4'', N''international'', N''club'', N''Real Santander'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8425c47d-34a9-5ed9-81d2-909ca254ce84'', N''international'', N''club'', N''Rionegro Águilas'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a679c04-ddbf-52f4-9aaa-0d7c0db6bd8c'', N''international'', N''club'', N''Tigres FC'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''55a54144-7ab9-5d56-8977-f934f977a99c'', N''international'', N''club'', N''Unión Magdalena'', N''Colombia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f5508a97-cbf8-5b2c-b39e-0d5b4ba4d355'', N''international'', N''national_team'', N''Comoros'', N''Comoros'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4ff643ee-f60e-5fd8-b73b-e96d67d7227a'', N''international'', N''national_team'', N''Congo'', N''Congo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f18997b5-06d6-5ed2-809b-4f76b76f7a10'', N''international'', N''club'', N''AS Vita Club'', N''Congo Dr'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f80da598-298e-5dc6-be34-38f6116288d2'', N''international'', N''national_team'', N''Cook Islands'', N''Cook Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''39f40622-61a3-516e-bed3-ae7a85eb87ae'', N''international'', N''club'', N''AD Guanacasteca'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''88d78631-40a4-5328-9c89-0aec9e01c232'', N''international'', N''club'', N''AD Municipal Liberia'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''30ceb0c5-c7ef-5e05-a264-2d3f7060cef3'', N''international'', N''club'', N''AD San Carlos'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fb70629c-9557-554d-b379-d60b5414deb0'', N''international'', N''club'', N''ADR Jicaral'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''affa8a32-a573-5981-ba91-1efdc9ad0949'', N''international'', N''club'', N''Carmelita'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73ee3983-a709-50a4-84fa-1f696de16cda'', N''international'', N''national_team'', N''Costa Rica'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''78f9fb17-500a-5354-8d63-5c49e7a3babe'', N''international'', N''club'', N''CS Cartaginés'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d43a1b22-457d-54c2-afd2-7fe965eefa72'', N''international'', N''club'', N''CS Herediano'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''591f933a-a986-591c-9992-aaf4eb43504c'', N''international'', N''club'', N''Deportivo Saprissa'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''98f1820c-c5ba-585f-909c-af3db72fe59b'', N''international'', N''club'', N''Guadalupe FC'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''835eaffe-f5fa-50ab-ab82-f1421e141d63'', N''international'', N''club'', N''LD Alajuelense'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''77d55dee-fd6c-5983-ae78-d3e03bb84a07'', N''international'', N''club'', N''Limón FC'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5973d7b0-a6e6-5a3c-9b8c-cdec54bc759b'', N''international'', N''club'', N''Municipal Grecia'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6746bfa4-0eb0-5d02-a83b-7d8d5e90aa61'', N''international'', N''club'', N''Municipal Pérez Zeledón'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''98ffe975-6b6d-5235-82f9-49c6e2b66648'', N''international'', N''club'', N''Puntarenas FC'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''52a57de8-0ac9-5a7b-ad81-b8dfc85c185d'', N''international'', N''club'', N''Santos de Guápiles'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b742136-b96e-5ac8-9fde-19904d8a5615'', N''international'', N''club'', N''Sporting San José'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''362eaa9a-ac92-54b2-b847-06585052445c'', N''international'', N''club'', N''Universidad de Costa Rica'', N''Costa Rica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4953d097-a44c-5880-90e9-849a6e453e53'', N''international'', N''national_team'', N''Croatia'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b6abe12-dc21-5f43-b193-b99d475ce287'', N''international'', N''club'', N''GNK Dinamo Zagreb'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b27283a-b9be-5de7-8a85-b5035afdac0d'', N''international'', N''club'', N''HNK Gorica'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''408220b2-88cb-53c2-9d0f-dfa1167069c0'', N''international'', N''club'', N''HNK Hajduk Split'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''49c9857f-6a6f-53b1-9633-7ff3d24dcfc0'', N''international'', N''club'', N''HNK Orijent'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f4cbcca3-f942-509f-b793-eda139b48a5c'', N''international'', N''club'', N''HNK Rijeka'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e1e6d45f-9380-566e-9baa-5fd1de0eaa7f'', N''international'', N''club'', N''HNK Vukovar 1991'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''959080a1-5429-5257-ba58-eac7aedf3e8d'', N''international'', N''club'', N''HNK Šibenik'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1cf793f7-7b8a-5955-a744-ab35664909f8'', N''international'', N''club'', N''NK Croatia Sesvete (1957-2012)'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80a52b20-3c5c-53d8-9aa3-310e7277d1cc'', N''international'', N''club'', N''NK Hrvatski Dragovoljac'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8d83b518-8a52-5934-8061-bf9b9036a70d'', N''international'', N''club'', N''NK Istra 1961'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''891b6c97-7482-50dd-b5e2-7e2da16669f0'', N''international'', N''club'', N''NK Kamen Ingrad (1929-2008)'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b2b699b-a06e-5787-8709-169fe6397e35'', N''international'', N''club'', N''NK Karlovac'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6ea708b0-d302-5155-8174-f94d8ae13582'', N''international'', N''club'', N''NK Lokomotiva Zagreb'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5f295d90-a84b-5970-a715-e19ae6e2b4f7'', N''international'', N''club'', N''NK Lučko Zagreb'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''71f686b2-d1fa-5f4d-9649-a2bfb66b1153'', N''international'', N''club'', N''NK Međimurje Čakovec'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''923008c5-4003-5c26-be6e-28189f66574b'', N''international'', N''club'', N''NK Osijek'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''53d84063-f226-5ff4-b609-2df3e326fc02'', N''international'', N''club'', N''NK Rudeš'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a398391-beb9-5300-9b74-c0d24a4bc6f5'', N''international'', N''club'', N''NK Slaven Belupo'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d6eb176a-3139-581a-b495-da19e9972fea'', N''international'', N''club'', N''NK Trešnjevka Zagreb'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4066af2d-cc37-504e-8b22-e7febb72630e'', N''international'', N''club'', N''NK Varaždin'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1e931da5-6601-58fc-90bf-c90af3b1735f'', N''international'', N''club'', N''NK Zadar'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c1912af-c712-5224-8788-8b9b83e60d2d'', N''international'', N''club'', N''NK Zagreb'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''23f3c77e-1095-5ad6-bad8-531fdc4e88ca'', N''international'', N''club'', N''RNK Split'', N''Croatia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e377e0b5-2051-5342-be98-9d8c3390a628'', N''international'', N''national_team'', N''Cuba'', N''Cuba'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''cbd03fd4-8d89-533a-b30f-d211d4f777cc'', N''international'', N''national_team'', N''Curaçao'', N''Curaçao'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7b28c512-50b8-5870-84de-669da46dd17f'', N''international'', N''club'', N''AC Omonia Nicosia'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2111fc8d-3cb8-5f85-9ac3-12163e20bc38'', N''international'', N''club'', N''AEK Larnaca FC'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''67cc3306-b51e-5dcb-9eea-bb860f2522fd'', N''international'', N''club'', N''AEL Limassol'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9237784d-b332-58d3-b91d-97db55c3c17d'', N''international'', N''club'', N''AEZ Zakakiou'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01b3d41d-081a-58a7-bfd6-770effd58fe7'', N''international'', N''club'', N''Alki Larnaca FC (1948-2014)'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''012d92cb-dbaf-5c60-9e47-b3890e33c266'', N''international'', N''club'', N''Alki Oroklini'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6783646e-a277-5362-b8be-3ad7aecc568b'', N''international'', N''club'', N''Anorthosis Famagusta FC'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ae752f70-eee1-53a7-b5e0-f3f0c4104538'', N''international'', N''club'', N''APOEL Nicosia FC'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4f619996-c06d-5c98-b07a-1921279abbb5'', N''international'', N''club'', N''Apollon Limassol FC'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c6a93ac3-42fe-5cd5-8d65-3a39c10691bb'', N''international'', N''club'', N''Aris Limassol FC'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2f60490b-cff6-5d0a-ada4-cf63a650c00e'', N''international'', N''national_team'', N''Cyprus'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''636cc66d-67b5-5f03-adbf-2216fefa9b6d'', N''international'', N''club'', N''Digenis Morphou'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d668b4b3-771f-5505-8786-7cb5d7411582'', N''international'', N''club'', N''Doxa Katokopia FC'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4346f401-1e66-5ffa-aee2-0b1757a02d3c'', N''international'', N''club'', N''EPA Larnaca (1930-1994)'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''839585f2-4016-5486-bd64-cb2af95877b7'', N''international'', N''club'', N''Karmiotissa Pano Polemidia'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9accf045-08f6-5862-b4b5-805d5a279b54'', N''international'', N''club'', N''Olympiakos Nicosia FC'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0bff9eaf-c113-5d13-ac0d-3f7d1110e2a7'', N''international'', N''club'', N''Othellos Athienou'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8df42b1c-9c8b-5145-bb76-cea0305d7e95'', N''international'', N''club'', N''Pezoporikos Larnaca (1927-1994)'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12849e76-01a6-559a-8c8d-e264c656de90'', N''international'', N''club'', N''PΑC Omonia 29M'', N''Cyprus'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5e0ade7c-ab6f-5928-ae56-39c046b1e25d'', N''international'', N''club'', N''1. FC Slovácko'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2cff3174-933f-5431-bcb8-ccd1b818c74f'', N''international'', N''club'', N''1. SC Znojmo FK'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0f3cfd96-4eec-5721-973d-c0fdf7ba2aeb'', N''international'', N''club'', N''1. SK Prostějov'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1a27291f-69a0-5bd9-a4f3-cdac62886d05'', N''international'', N''club'', N''AC Sparta Praha'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f031365d-466c-5083-a375-6ad0fdc461f3'', N''international'', N''club'', N''Bohemians Praha 1905'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f88575ec-1855-50ca-86f6-766005473d0f'', N''international'', N''national_team'', N''Czech Republic'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f3e41209-f860-5a1b-9425-8a312cb9c648'', N''international'', N''club'', N''FC Baník Ostrava'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3797512d-5804-5ab3-94eb-13d1343e10e6'', N''international'', N''club'', N''FC Hradec Králové'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f1cf02eb-9cfa-5911-9df8-ab9b64158809'', N''international'', N''club'', N''FC LeRK Brno (1910-1995)'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''daf29880-be73-5a74-bf55-026767e31f6b'', N''international'', N''club'', N''FC Sellier & Bellot Vlašim'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0893542a-6997-548b-8336-e85507caa68f'', N''international'', N''club'', N''FC Silon Táborsko'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8ce922f5-d1c9-502c-9876-767a5da68fe6'', N''international'', N''club'', N''FC Slovan Liberec'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe57adec-a463-5e69-a622-ef62f37d13ba'', N''international'', N''club'', N''FC Vysočina Jihlava'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4d38be91-da67-521b-b495-6c90c4efcad9'', N''international'', N''club'', N''FC Zbrojovka Brno'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fee6a3b4-2917-5fc5-a44d-dd866bc0eb33'', N''international'', N''club'', N''FC Zlín'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cac357ff-cd83-538e-9c7f-94da4526c845'', N''international'', N''club'', N''FK Baník Sokolov'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''94e527a6-f085-5017-8568-246933eb529e'', N''international'', N''club'', N''FK Drnovice (1932-2006)'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9190331e-1a37-5073-8ca9-ed1864018627'', N''international'', N''club'', N''FK Dukla Praha'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb775d8f-eede-5410-9980-b0af78f03092'', N''international'', N''club'', N''FK Jablonec'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''da8e70da-c1aa-5cb9-9063-77c345f3126f'', N''international'', N''club'', N''FK Mladá Boleslav'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0ad7588b-1b3e-57be-8d27-4726c1b60693'', N''international'', N''club'', N''FK Pardubice'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1cb92453-7193-577d-8081-a6fff2bd32a8'', N''international'', N''club'', N''FK Příbram'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''24d2b66a-e986-589f-ac38-c9630f22f83f'', N''international'', N''club'', N''FK Slavoj Vyšehrad'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe932530-1ff5-5510-adec-0f5622292a58'', N''international'', N''club'', N''FK Teplice'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''445be733-048c-583f-8f6b-7ef3cbfe558b'', N''international'', N''club'', N''FK Třinec'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''59fc8bbe-d53a-5c9a-ac9d-3a79bebd835a'', N''international'', N''club'', N''FK Varnsdorf'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c62611a-6e42-5e39-9150-d2b5bec944ec'', N''international'', N''club'', N''FK Viktoria Žižkov'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''227b4f50-f06b-5adb-8152-e6449ce910f2'', N''international'', N''club'', N''FK Ústí nad Labem'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b3e47ad-4638-54fd-b91f-d6aff0d34d2a'', N''international'', N''club'', N''Hanácká Slávia Kroměříž'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''934856c3-0b55-5a11-993c-d3a9761c53a9'', N''international'', N''club'', N''MFK Chrudim'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8d7c982-09bc-536d-9226-eb68e95de1b3'', N''international'', N''club'', N''MFK Karviná'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''050bebe6-6368-56f9-841f-aed5640927c7'', N''international'', N''club'', N''MFK Vyškov'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''750aa8bc-d0bc-5fef-9b4c-99e1f358a922'', N''international'', N''club'', N''MFK Vítkovice'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''22a4fc49-c0b6-5a84-98b9-7130ffa4b96e'', N''international'', N''club'', N''SFC Opava'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cfc6b84c-441c-5f8e-916c-8cda8bde5b1a'', N''international'', N''club'', N''SK Dynamo České Budějovice'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c91efca8-2b28-5193-ba39-45d8cfead268'', N''international'', N''club'', N''SK Kladno'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''83d38f60-58e6-5ead-b586-f9900591766a'', N''international'', N''club'', N''SK Líšeň'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3d46f1b1-1cac-52bc-8b05-63655061a374'', N''international'', N''club'', N''SK Sigma Olomouc'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d24b9c51-936e-5dd2-8542-78a9641c691c'', N''international'', N''club'', N''SK Slavia Praha'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e34fee09-7bbe-5bc4-8f6b-3201235c1e05'', N''international'', N''club'', N''Viktoria Plzeň'', N''Czech Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d427d92e-4415-5c8c-9694-c622becc63c2'', N''international'', N''national_team'', N''DR Congo'', N''DR Congo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''79d8b936-89c9-55ae-9cee-42828ea27cb2'', N''international'', N''club'', N''Aalborg BK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93cc7853-789b-5ca2-b3c2-21ec2c0276b1'', N''international'', N''club'', N''AC Horsens'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6a88d330-a14d-5cc8-9c54-9c2cd4a95e7e'', N''international'', N''club'', N''AGF Aarhus'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ac8430df-3a4c-5f26-a8ab-9a859575a429'', N''international'', N''club'', N''Akademisk Boldklub'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1697ebca-0dd1-50ad-8ab1-db11d7e94cfa'', N''international'', N''club'', N''B 1901 Nykøbing (1901-1994)'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''feeea7f1-6579-5aa7-8855-092be62f2e9f'', N''international'', N''club'', N''B 1903 København (1903-1992)'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''86151fa0-b763-59b3-a684-1fd7d5c8af28'', N''international'', N''club'', N''B 1908 Amager'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3aea5b83-01fa-5474-859b-da0afb3d5fb4'', N''international'', N''club'', N''B 1909 Odense'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d2ad065e-7186-5765-adde-e0b16b345d2b'', N''international'', N''club'', N''B 1913 Odense'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8320ad9d-4131-56fd-be4d-e3e65264260d'', N''international'', N''club'', N''B93 København'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7fe955f5-9aa5-5871-8b63-527c0d512ec3'', N''international'', N''club'', N''BK Frem'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ac11887b-f311-55a6-89bc-cf0653091307'', N''international'', N''club'', N''BK Fremad Amager'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''88c93bbd-3afe-5b10-8582-9c9be39869c7'', N''international'', N''club'', N''Brøndby IF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1fd93a81-917f-5ea3-ac42-17d50e168141'', N''international'', N''club'', N''Brønshøj BK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5365bd18-2c2e-5e16-8c20-060596a23bc2'', N''international'', N''national_team'', N''Denmark'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''36dd933c-07bc-50cd-a9d8-fa354e789c2d'', N''international'', N''club'', N''Esbjerg fB'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9664ee8-f612-5ad4-9efb-4d0d58d39a02'', N''international'', N''club'', N''FC Fredericia'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6f7a0a10-8679-5bc6-9162-88b8b42b42ba'', N''international'', N''club'', N''FC Helsingør'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8060f655-b699-5a56-97fa-530f21632ca5'', N''international'', N''club'', N''FC København'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6c666450-8eaf-5d42-a9a4-129738487d6f'', N''international'', N''club'', N''FC Midtjylland'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4964d65f-b44b-5825-8be4-2d3ea0899e1c'', N''international'', N''club'', N''FC Nordsjælland'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''723ced9a-c567-53d2-b444-cff8ddbc0523'', N''international'', N''club'', N''FC Roskilde'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca358c15-40f5-5464-851b-83b6ec8ed09e'', N''international'', N''club'', N''FC Vestsjælland'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''0c2bda86-37c8-5bd9-b57d-2fe9f939d362'', N''international'', N''club'', N''HB Køge'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1755f319-cdfd-53c0-98ab-a8ad872f8b8a'', N''international'', N''club'', N''Hellerup IK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''831695b3-26a9-5d24-b660-eb317638878b'', N''international'', N''club'', N''Herfølge BK (1921-2009)'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7442eef8-dc3a-5301-b656-a91fb370791c'', N''international'', N''club'', N''Hillerød Fodbold'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c8a2d5dd-2ffa-5f6c-8af9-eb9abc6fd708'', N''international'', N''club'', N''Hobro IK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dfa0fb6c-8db9-57d8-8139-c4c75fd1ee6a'', N''international'', N''club'', N''Holbæk B&I'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a87dcbd-0be5-5c09-9909-f47c17f20867'', N''international'', N''club'', N''Hvidovre IF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5d70499e-3833-5569-b587-5160aa6a5584'', N''international'', N''club'', N''Ikast FS (1935-1999)'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9ed82ec9-ffd1-52fc-83b2-d7b107842c37'', N''international'', N''club'', N''KB København (1876-1992)'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''71f3931b-ab33-5a06-96b1-0f8c6916c878'', N''international'', N''club'', N''Kolding IF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''920f1c41-f59c-5966-8e23-cef850cd9f3c'', N''international'', N''club'', N''Køge BK (1927-2009)'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2ac8710f-d6a0-577e-b961-c5c2e45324ec'', N''international'', N''club'', N''Lyngby BK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''53acdb10-01c4-5978-b490-a7d9ba0ea3bc'', N''international'', N''club'', N''Middelfart BK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b641f581-5c92-5e02-9f05-24def71dd30d'', N''international'', N''club'', N''Nykøbing FC'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6a7409f4-0ec7-5d5d-890f-25f7d97b69b3'', N''international'', N''club'', N''Næstved BK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c16df360-7359-567d-89d4-8fb12a8e9bf3'', N''international'', N''club'', N''Odense BK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b8230b4-5d12-589b-8f1d-d37130fc218e'', N''international'', N''club'', N''Randers FC'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''98cb553a-d5ce-5397-9494-90452f8f0d60'', N''international'', N''club'', N''Randers Freja'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''836f8ff0-a703-596c-9604-7ee19f894487'', N''international'', N''club'', N''Silkeborg IF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8288ef6-ac5f-5f18-a09c-d39b41db5e82'', N''international'', N''club'', N''Skive IK'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''905c7eb4-fb01-5167-ac5a-c85bc87ceeee'', N''international'', N''club'', N''Sønderjysk Elitesport'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e6c4aaea-b763-548e-8c7d-07538ace52ab'', N''international'', N''club'', N''Thisted FC'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b1a1b78-4986-525f-98ea-fa4afff3dbc5'', N''international'', N''club'', N''Vanløse IF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2cce8c86-bf46-5f86-bcd9-4ef3e5173b65'', N''international'', N''club'', N''Varde IF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d59b5637-bf5e-5c2b-8f22-dce804dea9f9'', N''international'', N''club'', N''Vejle'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''43bb9ffc-3670-58eb-8506-0af39c01af23'', N''international'', N''club'', N''Vendsyssel FF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''186abe8f-0c59-5d7f-9d9e-4b06bb3f1190'', N''international'', N''club'', N''Viborg FF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a6b0ce0-1588-57e5-a4b2-2eecf22db851'', N''international'', N''club'', N''Viby IF'', N''Denmark'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9215acc-25d2-5087-a8f5-09a6594f4ed9'', N''international'', N''national_team'', N''Djibouti'', N''Djibouti'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7c7170e3-e427-5fe3-bdc6-29bfb2d820a8'', N''international'', N''national_team'', N''Dominica'', N''Dominica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a8df7c71-014b-5e2f-96e9-b3da452904ca'', N''international'', N''national_team'', N''Dominican Republic'', N''Dominican Republic'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8eaebb24-68ce-55b2-b59e-ee591f4751f0'', N''international'', N''club'', N''América de Quito'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c512d275-24f4-5c6b-9577-99fe35cdda53'', N''international'', N''club'', N''Barcelona Guayaquil'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''13e38d5e-b195-5784-b553-1a3d53cd3acd'', N''international'', N''club'', N''CD Cuenca'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e95e3b35-7368-567a-b016-54a2d43a907f'', N''international'', N''club'', N''CD Olmedo'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4669892c-e21d-5e3e-9a5f-ee72e26ac6a5'', N''international'', N''club'', N''CD Técnico Universitario'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c76e07f5-a2c3-5743-9590-df08b957af0a'', N''international'', N''club'', N''CD Universidad Católica del Ecuador'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0ed8d349-77a6-5e25-b9fb-6b5c9fdbfe8b'', N''international'', N''club'', N''CS Emelec'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5ca29cca-9f03-59df-a063-148e706d4c29'', N''international'', N''club'', N''CSD Macará'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''20e50fdb-1db6-5809-9f97-4a52ca694ca6'', N''international'', N''club'', N''Cumbayá'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''62a5b777-368a-54ac-8a93-46a003311190'', N''international'', N''club'', N''Delfín SC'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''88869670-090d-5361-86f1-5a5f5523cbe7'', N''international'', N''club'', N''Deportivo Quito'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''66379b80-3d29-513f-b86e-d2e8388988ca'', N''international'', N''national_team'', N''Ecuador'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1f09c7b9-2de3-58ef-ba81-c3d5efee2215'', N''international'', N''club'', N''El Nacional'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ed9c404e-0dc4-5785-814d-f982869fa50c'', N''international'', N''club'', N''Fuerza Amarilla SC'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ffe16d1a-2939-5c75-aaf3-db36365b1dc2'', N''international'', N''club'', N''Guayaquil City FC'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b95b9c9-c1f3-5420-9c71-daf241bbf3d3'', N''international'', N''club'', N''Imbabura'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a7aa0a1-61f7-5dc6-aa71-dee4c7ade08b'', N''international'', N''club'', N''Independiente del Valle'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''91eccab2-38de-542d-8fbe-1d504a48aa4f'', N''international'', N''club'', N''LDU Loja'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3485f8f4-f8f8-5273-8845-4b1f4327b2fc'', N''international'', N''club'', N''LDU Quito'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ad46ba8f-9f9d-539c-a0ca-e6fc4d584656'', N''international'', N''club'', N''Libertad'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5444dd8c-ecdc-53da-b80e-bacd5a064683'', N''international'', N''club'', N''Mushuc Runa SC'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''acb9b910-f652-5707-9516-c44b1d99f39b'', N''international'', N''club'', N''Orense'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a3532fd7-7a0c-5fb3-bcc5-6bd2e55821e2'', N''international'', N''club'', N''SD Aucas'', N''Ecuador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f6a2827f-0386-5b53-8077-f15e234fac87'', N''international'', N''national_team'', N''Egypt'', N''Egypt'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''05051276-40a9-5e39-8a14-d89960383f5e'', N''international'', N''club'', N''Alianza FC'', N''El Salvador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''22c68f69-35c2-528a-b42e-eadc0ffe4fb4'', N''international'', N''club'', N''Club Deportivo FAS'', N''El Salvador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fba205ae-ab29-530a-86d2-034854cfe85d'', N''international'', N''club'', N''Club Deportivo Águila'', N''El Salvador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f26864d8-622e-54b3-8dee-bd359d15828b'', N''international'', N''national_team'', N''El Salvador'', N''El Salvador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb2039fa-37fd-52be-ba25-0543992497d2'', N''international'', N''club'', N''I. Metapán'', N''El Salvador'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b2fc899-17a9-5b46-828d-fdf420110d1b'', N''international'', N''club'', N''Accrington FC (1878-1896)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9674775-3a69-5d70-9854-97694fc03bd2'', N''international'', N''club'', N''Accrington Stanley FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''38f1563e-fe6b-581e-a2c2-b84f426c40c8'', N''international'', N''club'', N''AFC Bournemouth'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b9aa2b63-83a8-5305-bca1-3808692398b9'', N''international'', N''club'', N''AFC Fylde'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''559ed178-c282-5a63-9baa-e60faf5ade5a'', N''international'', N''club'', N''AFC Rushden & Diamonds'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''05033f51-3e40-5341-b083-34f3b8e050b6'', N''international'', N''club'', N''AFC Telford United'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f348bba-6d49-5a79-8911-0493850cf90f'', N''international'', N''club'', N''AFC Wimbledon'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6c10c87a-4653-5fe4-b91a-9af3e8b11ee6'', N''international'', N''club'', N''Aldershot Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''592bb971-9324-5413-a49d-28a72f660820'', N''international'', N''club'', N''Alfreton Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7ed7743b-5dc4-56e2-9398-a8f9245dd998'', N''international'', N''club'', N''Altrincham FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80ffb7a9-368b-59a8-9500-8eff4ac8e5de'', N''international'', N''club'', N''Arsenal FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c017483-9224-5801-bea8-d232fbcae447'', N''international'', N''club'', N''Ashington AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b06f0b50-a0b3-5629-be12-2cae10a508e1'', N''international'', N''club'', N''Aston Villa FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e32c88e-7bbb-51b8-b498-a53da2f6d774'', N''international'', N''club'', N''Atherton Collieries'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f6935eac-f3f0-5f54-b944-75d65ae5c16c'', N''international'', N''club'', N''Barnet FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fca8c75c-8b0c-5ea4-93ca-be32d0dfe7a8'', N''international'', N''club'', N''Barnsley FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b936ccea-73d2-5c5b-aeed-65b9f2bee455'', N''international'', N''club'', N''Barrow AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''042cdb4d-01e0-52da-96ee-f4ef9f5bd4bf'', N''international'', N''club'', N''Bath City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''86cf7b85-0000-5f26-af8e-d59b8159b9db'', N''international'', N''club'', N''Berwick Rangers'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6a701282-eaa2-55f4-b375-6226b3b205aa'', N''international'', N''club'', N''Billericay Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0662045c-5dc1-58b5-b15d-16e2ca689696'', N''international'', N''club'', N''Birmingham City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21a5da22-148a-559c-96ee-e5489430fae6'', N''international'', N''club'', N''Blackburn Rovers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bce451b6-5e10-5455-9de1-4af887794948'', N''international'', N''club'', N''Blackpool FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7d6d8294-5581-5c66-9e1f-a66cbd0e23ca'', N''international'', N''club'', N''Bolton Wanderers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''77373092-a8e2-5202-b70f-c8bfd4363fb7'', N''international'', N''club'', N''Bootle FC (1879-1893)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''efa422a9-401a-557b-8403-4af722e717e6'', N''international'', N''club'', N''Boreham Wood FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5d11acd9-ea97-559d-92e7-a4a6ee148e36'', N''international'', N''club'', N''Boston United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''11afa97d-a420-502c-97f1-1185f44802ea'', N''international'', N''club'', N''Bradford City AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f28c91a2-e825-5322-8f9b-de6ddc0d1c80'', N''international'', N''club'', N''Bradford Park Avenue AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''87252cd1-e247-5972-804a-7247982cd8cb'', N''international'', N''club'', N''Braintree Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f49a48ca-c7e5-5129-a26e-cdb75acf66d5'', N''international'', N''club'', N''Brentford FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''13042edf-8d14-5989-a5c4-7c182e084883'', N''international'', N''club'', N''Brighton & Hove Albion FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80fc795c-48d3-52a3-9e08-a43e8aa6aa1f'', N''international'', N''club'', N''Bristol City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eaa2acee-140a-5bb3-bdb4-cf0eedf6dd56'', N''international'', N''club'', N''Bristol Rovers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aaf7bb36-b961-5416-b082-ebaa00e64c2f'', N''international'', N''club'', N''Bromley FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5d767b5e-f9d6-57aa-a9d4-192f9d8ddefe'', N''international'', N''club'', N''Burnley FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8076b2c8-98e6-5ecd-9363-687656da9d15'', N''international'', N''club'', N''Burton Albion FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''06914752-632a-5e12-9494-1fbb8a9e1c63'', N''international'', N''club'', N''Burton Swifts FC (1871-1901)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8e00e4bb-5f9b-54da-a8ce-d3e7ea044144'', N''international'', N''club'', N''Burton United FC (1901-1910)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c6b7374e-3b72-5573-b811-466e5a33804d'', N''international'', N''club'', N''Burton Wanderers FC (1871-1901)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a55e7c89-ac16-5497-a071-9ccb6106c378'', N''international'', N''club'', N''Bury FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''37f80bea-85e0-5ca1-8864-3570682e6160'', N''international'', N''club'', N''Cambridge United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c60c9e8-94c7-52e6-84c6-71c7972a11ba'', N''international'', N''club'', N''Canvey Island FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''39dbfa51-f9e6-5958-bdbb-45fbd79a0647'', N''international'', N''club'', N''Carlisle United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''571a5f59-5d87-5f2c-afb1-20ab12ff4c98'', N''international'', N''club'', N''Carshalton Athletic FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c8707faf-0af3-55d8-87b4-6fe75a160410'', N''international'', N''club'', N''Charlton Athletic FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b398c740-72d9-5d1b-807b-aa6ea8d1aa94'', N''international'', N''club'', N''Chelsea FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''041d4f99-4c1b-5e73-8d55-70256c1facfd'', N''international'', N''club'', N''Cheltenham Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6c0a907f-e25c-5f87-8082-8a3ece2b6019'', N''international'', N''club'', N''Chester FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24434b72-d300-535e-8d6f-360a45660cd4'', N''international'', N''club'', N''Chesterfield FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''662249ba-14a3-5928-b2d6-662e8dff088c'', N''international'', N''club'', N''Chichester City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''879f62e2-14e7-59d4-8a4b-40884f271cbd'', N''international'', N''club'', N''Chippenham Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''757421cd-2602-5567-bb2e-2047fb0868aa'', N''international'', N''club'', N''Chorley FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c33f8e02-f0b7-50a0-9c04-962b04ef4ca6'', N''international'', N''club'', N''Colchester United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5540863f-e73a-5fb0-a1c3-42717b12c437'', N''international'', N''club'', N''Coventry City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''36d65f43-5766-560a-8fb7-bb560b251a86'', N''international'', N''club'', N''Crawley Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0a6d3946-ce50-5737-ab88-c0dc96b1c28c'', N''international'', N''club'', N''Crewe Alexandra FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''904be915-2407-5832-9110-0662ed4e1347'', N''international'', N''club'', N''Crystal Palace FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''11ae729a-fa0b-5177-a75c-aec9ad7b6769'', N''international'', N''club'', N''Dagenham & Redbridge FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fef34d6f-e34c-51e2-8d1f-7bc6f8e823da'', N''international'', N''club'', N''Darlington FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''76915d2d-7628-5b0d-9bda-006e0904ccfc'', N''international'', N''club'', N''Dartford FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9fcdaa8b-3e75-5ff4-a1b5-02940d1cdc86'', N''international'', N''club'', N''Darwen FC (1870-2009)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1df17bd8-6c48-5d5a-ab79-d4e92f57ab33'', N''international'', N''club'', N''Derby County FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0fffce3-b597-51f5-9b98-666e8956b273'', N''international'', N''club'', N''Doncaster Rovers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''82cd4801-6edf-5518-a2b9-30c33dfcf178'', N''international'', N''club'', N''Dorking Wanderers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1782160a-f833-5a81-b3a0-95de0b709ed9'', N''international'', N''club'', N''Dover Athletic FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''71e46ad1-bacc-57fa-9f88-73b24644ef46'', N''international'', N''club'', N''Droylsden FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''262db920-c87f-5460-80bf-da102527f67a'', N''international'', N''club'', N''Dulwich Hamlet FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b44f2343-d660-5610-8c49-7f0b2dda8c7b'', N''international'', N''club'', N''Durham City AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''55f712aa-b7cc-55bf-b6b2-bd67c685fa38'', N''international'', N''club'', N''Eastbourne Borough FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''509610ca-48a6-58c7-aae8-7d5979e29ef3'', N''international'', N''club'', N''Eastleigh FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''83272e03-11cb-5e61-9951-2c94ec5388bf'', N''international'', N''club'', N''Ebbsfleet United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb82087b-3cbf-5bb8-93f0-6b5fd874df89'', N''international'', N''national_team'', N''England'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe851adc-4197-5b05-905e-92bef32577d8'', N''international'', N''club'', N''Everton FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''69c840ab-8dd2-52eb-8676-ce4286d8c1bd'', N''international'', N''club'', N''Exeter City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a65cc9f-f56e-5459-8585-79b76189e0e2'', N''international'', N''club'', N''Farsley Celtic FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8bcfdef7-dd06-5039-b62e-a9c8b4a379e0'', N''international'', N''club'', N''FC Halifax Town'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''abd650ee-82dc-5774-b515-386fbd594475'', N''international'', N''club'', N''Fleetwood Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''656ab4e3-1017-5c03-91f3-876ec0a88e25'', N''international'', N''club'', N''Forest Green Rovers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e925802c-aad3-5df7-b9d0-9e258ab25798'', N''international'', N''club'', N''Fulham FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fc4d1b75-52ce-5cf7-b870-e6673d090283'', N''international'', N''club'', N''Gainsborough Trinity FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0284082-fbf7-5620-a015-329d356bfe3a'', N''international'', N''club'', N''Gateshead FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d019da6e-5e23-5445-9881-a0e25ef0b307'', N''international'', N''club'', N''Gillingham FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70a8bef0-6e7f-560e-8a5c-8b16cd58c4b8'', N''international'', N''club'', N''Glossop North End AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''566c9571-63b4-57e8-aeba-6c06988de8a2'', N''international'', N''club'', N''Grays Athletic FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7ac255d4-7c5a-5a4b-8077-7656459fd44d'', N''international'', N''club'', N''Grimsby Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b99d43db-68c5-5bfc-84c2-4deb868973ca'', N''international'', N''club'', N''Guiseley AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca168d0e-d479-512d-b2c1-df1b34fc5b0e'', N''international'', N''club'', N''Hampton & Richmond Borough FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''307d3ba2-5f0f-5831-b524-feb905382e73'', N''international'', N''club'', N''Haringey Borough FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3bfdbe78-b8c1-5ab4-a072-29c680b4d886'', N''international'', N''club'', N''Harrogate Town AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''058c8bf8-e0b8-537b-8e51-1214ce880653'', N''international'', N''club'', N''Hartlepool United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''20fdb5bc-143a-5247-af38-d6143bb12d2f'', N''international'', N''club'', N''Havant & Waterlooville FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d3b2630-0a91-53df-b3dc-138c8b5417de'', N''international'', N''club'', N''Hayes & Yeading United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6765a1a5-8087-53b7-80e8-18867b5763ec'', N''international'', N''club'', N''Hereford FC (2014-)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a773f961-85ea-51bb-a294-7d6143dc9d19'', N''international'', N''club'', N''Hereford United FC (1924-2014)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''853ededd-cbc0-56a6-b50c-ab75e1a5574f'', N''international'', N''club'', N''Histon FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de5eb421-6378-512e-8e8b-c66d812f5cde'', N''international'', N''club'', N''Hitchin Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''be19afa6-9758-5d26-88dd-b96035996ace'', N''international'', N''club'', N''Huddersfield Town AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''298c0358-81a5-5b44-9bf6-e5b4e29e8bfb'', N''international'', N''club'', N''Hull City AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''791ce944-bba8-5fa5-a584-ff86721963f2'', N''international'', N''club'', N''Hyde United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ce490ddf-00a1-552b-9650-363959d9e752'', N''international'', N''club'', N''Ipswich Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3c1e8531-6c3b-54f7-8ea2-1430a8f7f6a8'', N''international'', N''club'', N''Kettering Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e84e1bfc-5355-5aa6-8ea6-f51ae4889dcc'', N''international'', N''club'', N''Kidderminster Harriers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e34dd582-0b4f-54d7-8f2c-1846e794a323'', N''international'', N''club'', N''King''''s Lynn FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7e946ea-5c4e-58fb-949f-20f9663cfd1d'', N''international'', N''club'', N''Kingstonian FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''edf24425-38cd-576d-8def-9146148f4c1c'', N''international'', N''club'', N''Leeds City FC (1904-1919)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''14191ef7-4f98-5f4d-a88d-1eefd6abe4e3'', N''international'', N''club'', N''Leeds United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''190d734a-7680-5b78-b06e-54b025d45e4a'', N''international'', N''club'', N''Leicester City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''faf5531f-876a-51e3-a69c-9d1a5e98cf22'', N''international'', N''club'', N''Lewes FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16052dc8-d065-566d-9b9f-0ce00c1fc44b'', N''international'', N''club'', N''Leyton Orient FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''60ad23a0-1575-5c8c-98b3-cf110e1f7e44'', N''international'', N''club'', N''Lincoln City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''43924fc5-27d9-5e02-b1bb-10729d12aa02'', N''international'', N''club'', N''Liverpool FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a2f68891-885f-5553-9048-3edc8955af02'', N''international'', N''club'', N''Loughborough FC (1886-1900)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''996cfcba-c547-57ee-ae8f-1363adef303a'', N''international'', N''club'', N''Luton Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3035af4-c281-51c6-b734-8912336cfe30'', N''international'', N''club'', N''Macclesfield Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''41a68138-5daa-5995-89e0-7f0aeca10ac6'', N''international'', N''club'', N''Maidenhead United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''06c9bcdf-edae-5e23-8ab6-91ad366d25cf'', N''international'', N''club'', N''Maidstone United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7b449ffe-bbb4-5d4b-8722-ba3d0f185ba7'', N''international'', N''club'', N''Maldon & Tiptree FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c0122c85-778e-5349-81a4-d7f59093f725'', N''international'', N''club'', N''Manchester City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dc5fea92-fe4f-5729-ab0f-f94ec2639f6f'', N''international'', N''club'', N''Manchester United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''26a07d7f-cfe8-5fe8-adc4-a0dba2be52af'', N''international'', N''club'', N''Mansfield Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''989757f8-36fe-5812-81a8-e3d8b32f3883'', N''international'', N''club'', N''Metropolitan Police FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5cc8edf-93ed-5c3a-840c-862d7244f855'', N''international'', N''club'', N''Middlesbrough FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''626b472f-94f2-5091-9587-68d9f4e1653a'', N''international'', N''club'', N''Middlesbrough Ironopolis FC (1889-1894)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''352ee5b5-e562-5eaf-9f45-b2e3506ccfd3'', N''international'', N''club'', N''Millwall FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2fd2037b-e5b5-56f9-a8d3-125aac3ad63d'', N''international'', N''club'', N''Milton Keynes Dons FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''02ece65c-f322-59c5-9216-d93b681c2a89'', N''international'', N''club'', N''Morecambe FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eab4eed1-01f4-5228-b634-bcc3aa77d763'', N''international'', N''club'', N''Nantwich Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''23c9d10d-1f19-54fb-a6bf-250427565f64'', N''international'', N''club'', N''Nelson FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c6ce064-a74d-5ce0-a9aa-1a1cfda987c6'', N''international'', N''club'', N''New Brighton Tower FC (1898-1901)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b05e9b7-d5f7-5cda-a2e1-f6b8e085cf52'', N''international'', N''club'', N''Newcastle East End FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''07c7bcaf-2a52-519d-aeed-63842a92dfd7'', N''international'', N''club'', N''Newcastle United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5dcb0bef-1cd3-5453-86fc-66ba0c3e9211'', N''international'', N''club'', N''Newcastle West End FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4df2b41c-b879-54ed-85d3-84748a95829d'', N''international'', N''club'', N''North Ferriby United AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''50192cf4-660d-56b8-9a4b-58e40ce8d0b4'', N''international'', N''club'', N''Northampton Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''50e8e463-0835-5dee-bfdf-00f50df78c32'', N''international'', N''club'', N''Northwich Victoria FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6958ae0d-2444-5fb6-a06c-edae62cbf26c'', N''international'', N''club'', N''Norwich City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bdd11ad9-3a42-5a89-ba39-e53dccf0d838'', N''international'', N''club'', N''Nottingham Forest FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a5cdfe4-84e2-518c-a8f6-deaf0ceae975'', N''international'', N''club'', N''Notts County FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70a0540a-fe1d-5f50-a626-db9ac3b37cbb'', N''international'', N''club'', N''Nuneaton Borough FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e28aca2f-0f01-54c4-8c2b-9a2d974c5e9b'', N''international'', N''club'', N''Oldham Athletic AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''021c787b-ea07-5197-86b1-131ef1b2714a'', N''international'', N''club'', N''Oxford City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''335ee175-ea24-5416-ba08-38fde22de9fe'', N''international'', N''club'', N''Oxford United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d7de759-7a03-5941-9661-f79b231765dd'', N''international'', N''club'', N''Peterborough United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e66806a9-113d-5bbb-81af-7e0bb74e472a'', N''international'', N''club'', N''Plymouth Argyle FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66d88287-596a-5eec-b312-ab19db6c4357'', N''international'', N''club'', N''Port Vale FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0e5946bb-5051-5aa4-ba47-fbb562b45a30'', N''international'', N''club'', N''Portsmouth FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ccdab58d-db0a-5e3c-ac3e-bd6c6f5de3b6'', N''international'', N''club'', N''Preston North End FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f326b39-05ad-5d57-a209-e743f3d5ea63'', N''international'', N''club'', N''Queens Park Rangers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b59faf63-8ad9-5a4a-87e7-c3454e0c6677'', N''international'', N''club'', N''Reading FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''e954c12e-2a5a-5093-a894-4dbdbb4a6f9a'', N''international'', N''club'', N''Rochdale AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''11ddfdd7-e58f-568b-a3ea-e02b6d42b811'', N''international'', N''club'', N''Rotherham County FC (1870-1925)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6a132ef4-f3d5-5ac6-8679-297e77cbb30c'', N''international'', N''club'', N''Rotherham Town FC (1899-1925)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eb7682e8-84c9-554e-94a7-ed7f74230646'', N''international'', N''club'', N''Rotherham United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''460cf872-b99c-53c5-8329-16994c275b22'', N''international'', N''club'', N''Rushden & Diamonds (1992-2011)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d1442c6f-b58f-5499-93ef-44d81c708e77'', N''international'', N''club'', N''Salford City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a039b4b6-92ac-5b7f-84a6-ea7aaf594a58'', N''international'', N''club'', N''Salisbury City FC (1947-2014)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''75abd752-3184-51bf-ad78-12e075f83265'', N''international'', N''club'', N''Salisbury FC (2015-)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31ec75de-10e3-5181-9b1f-d43b5a15ed35'', N''international'', N''club'', N''Scarborough Athletic FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ad28ada5-b091-59e8-825c-11c42dfc812b'', N''international'', N''club'', N''Scarborough FC (1879-2007)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''55416790-2154-5e7a-bf9a-459e1f4ae6bc'', N''international'', N''club'', N''Scunthorpe United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ec1f9fd0-6ff2-5ee0-ae21-cf0c85548e6c'', N''international'', N''club'', N''Sheffield United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc5ece10-1395-5199-a1bd-bb95fe063c0f'', N''international'', N''club'', N''Sheffield Wednesday FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''91aae2cf-cc9c-5881-931e-e183eaf90e80'', N''international'', N''club'', N''Shrewsbury Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0e0f314c-746c-5bb6-a017-7d545dbd0753'', N''international'', N''club'', N''Slough Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c12126b1-5969-5996-a891-80e7d718b079'', N''international'', N''club'', N''Solihull Moors FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''74df8542-ca76-5d47-bc0f-702b9ef10dce'', N''international'', N''club'', N''South Shields FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3297b256-246f-59a1-af31-59e5dbadaa70'', N''international'', N''club'', N''South Shore FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9dd9a1cf-7271-5088-9314-378e3c0af4cd'', N''international'', N''club'', N''Southampton FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''140e2ab9-3d17-5123-af44-3a52a8429369'', N''international'', N''club'', N''Southend United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f54df282-c71e-5afe-9fc5-3fdea1a35bfe'', N''international'', N''club'', N''Southport FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6aa3cde1-a86d-59ce-a0a6-38b35530a04f'', N''international'', N''club'', N''St. Albans City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''992711a6-63cd-5184-a8af-07673b36711f'', N''international'', N''club'', N''Stafford Rangers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''97e56a2d-faa9-5940-b438-888822dee055'', N''international'', N''club'', N''Stalybridge Celtic FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ff60c742-357c-51d4-b5c7-0de8231009c0'', N''international'', N''club'', N''Stevenage FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6af31e7e-7b13-5940-88f9-c188d4072fe2'', N''international'', N''club'', N''Stockport County FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0c68b900-eba3-5b7a-a584-673f22a9dd92'', N''international'', N''club'', N''Stoke City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''973b0cc5-b7f1-568f-a23a-ac606ea6586e'', N''international'', N''club'', N''Stourbridge FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''049eb7a0-668e-5f34-a63b-d886b441bc6a'', N''international'', N''club'', N''Sunderland AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf776d9f-a0d0-56c5-b3ee-9f8301ca4c33'', N''international'', N''club'', N''Sutton United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0c0c7fe4-f05a-576c-86d9-2881fd5f9e25'', N''international'', N''club'', N''Swindon Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a1483195-318f-50d5-8ee4-b97c25a574aa'', N''international'', N''club'', N''Tamworth FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7bfb331c-6878-5f7a-a944-7c76ef18c93d'', N''international'', N''club'', N''Telford United FC (1872-2004)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ecfa935f-1249-5f88-a23d-de0c59e437bb'', N''international'', N''club'', N''Thames AFC (1928-1932)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2cb13f91-f03b-5335-90fe-e5b7dd00d268'', N''international'', N''club'', N''Torquay United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1a0f47be-33bf-5c3d-9b57-769244a71f26'', N''international'', N''club'', N''Tottenham Hotspur FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3042c672-2297-581f-bf19-e8ab358333b1'', N''international'', N''club'', N''Tranmere Rovers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d511af7d-fe5c-531b-b3aa-8e5c58c504a0'', N''international'', N''club'', N''Walsall FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit))');
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] OFF;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] ON;
    EXEC(N'INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''c8a0da54-9e5e-501e-8b6c-4ac2df1c3476'', N''international'', N''club'', N''Watford FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''49180d70-1032-5a50-bd7f-b159c7aa84c7'', N''international'', N''club'', N''Wealdstone FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9c449cf-afc5-5674-836c-c1fa226c7130'', N''international'', N''club'', N''Welling United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f2067587-f932-5b03-a0fc-7aac2c112665'', N''international'', N''club'', N''West Bromwich Albion FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''379844f3-b230-5c56-addb-dc76647040ec'', N''international'', N''club'', N''West Ham United FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d239b7b5-2cb1-5883-84a5-c4e2a6d60729'', N''international'', N''club'', N''Weston-super-Mare AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2e95423b-4521-5505-8e3a-93423fa4f9d6'', N''international'', N''club'', N''Weymouth FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d1ccc4e0-2caf-581f-9fd8-6fea497f179c'', N''international'', N''club'', N''Wigan Athletic FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3d48d5fd-e8d2-56a9-85b6-b912aeacc3e6'', N''international'', N''club'', N''Wigan Borough FC (1920-1931)'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0a41c6d6-c66e-51d2-b68c-bc652f3ed229'', N''international'', N''club'', N''Wimbledon FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b7b7ef29-15e8-5839-9bd9-e01f8d530e0f'', N''international'', N''club'', N''Woking FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66d2bbd9-a164-5470-b43f-9ce8f2cd213c'', N''international'', N''club'', N''Wolverhampton Wanderers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4f02f9d4-e700-5c2b-954a-ea250292aafc'', N''international'', N''club'', N''Workington AFC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3deed26c-fa60-5a4a-9056-31c525db1a2c'', N''international'', N''club'', N''Wycombe Wanderers FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66c10880-89a3-5307-9efa-7294a7e0688b'', N''international'', N''club'', N''Yeovil Town FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''10fb730b-dd25-5163-b840-2eaf6dd15a73'', N''international'', N''club'', N''York City FC'', N''England'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8987a98f-e5bb-5ea9-af07-5033a06f3c70'', N''international'', N''national_team'', N''Equatorial Guinea'', N''Equatorial Guinea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d56250a6-7f79-5cde-8b0f-5c538b421d12'', N''international'', N''national_team'', N''Eritrea'', N''Eritrea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6d74eafa-4d00-5dec-912f-5245fbd7a82f'', N''international'', N''national_team'', N''Estonia'', N''Estonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe749970-3f25-5c07-8bb4-21364095c66e'', N''international'', N''club'', N''FC Lantana Tallinn (1994-1999)'', N''Estonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0fab761f-46af-53a8-8cdf-4409c0bd86cd'', N''international'', N''club'', N''FC Norma Tallinn (1959-1997)'', N''Estonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a33a58d-229a-5104-a7a4-a2902d26a956'', N''international'', N''club'', N''FC Nõmme United'', N''Estonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6eb77442-56df-5886-9d90-36a83e0f2dac'', N''international'', N''club'', N''JK Tulevik Viljandi'', N''Estonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2de3eb83-0151-5a35-b3a6-c0fe9cd3e634'', N''international'', N''club'', N''Paide Linnameeskond'', N''Estonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01b4c784-3a55-5e9c-a95c-375c49fcb424'', N''international'', N''club'', N''Pärnu JK Vaprus'', N''Estonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a8438b01-8e7e-5463-a89b-af2915817e15'', N''international'', N''national_team'', N''Eswatini'', N''Eswatini'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5e13413c-b162-5a02-924f-36513befac9d'', N''international'', N''national_team'', N''Ethiopia'', N''Ethiopia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5f915f11-c717-54b8-9fda-f4fd5d244207'', N''international'', N''club'', N''07 Vestur'', N''Faroe Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cfa2226f-617d-5f50-80e7-81d1ec0190ff'', N''international'', N''club'', N''B71 Sandoy'', N''Faroe Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''40810cf9-1259-5b88-9321-d3a6c2c8ac7d'', N''international'', N''national_team'', N''Faroe Islands'', N''Faroe Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b2e9b5f1-67a1-575d-bb08-2de76c800aca'', N''international'', N''club'', N''FC Suðuroy'', N''Faroe Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''98527941-62b6-5f7e-b3fb-7935cf502d13'', N''international'', N''club'', N''GÍ Gøta (1926-2008)'', N''Faroe Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e5174e66-6570-5244-8265-7536f3ad59e3'', N''international'', N''club'', N''VB Vágur (1905-2005)'', N''Faroe Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''734dd2aa-c34a-5928-a1f8-b6af0823aba3'', N''international'', N''club'', N''Víkingur Gøta'', N''Faroe Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2bafc0b3-26c6-58a7-aae1-6271f0d95342'', N''international'', N''club'', N''ÍF Fuglafjørdur'', N''Faroe Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''17bc4a63-6537-5256-b3e6-a2204099a9fd'', N''international'', N''national_team'', N''Fiji'', N''Fiji'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''22e9d41f-9111-5ab0-98d0-21c0eb181dad'', N''international'', N''club'', N''AC Oulu'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''45919d27-47e4-50ef-9436-036a751272ca'', N''international'', N''club'', N''AC Vantaan Allianssi (2002-2006)'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19c9fdc1-676c-5fdb-9666-76944188a636'', N''international'', N''club'', N''Ekenäs IF'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''844c9e72-c15a-54b3-8f66-4155a68b6b63'', N''international'', N''club'', N''FC Haka'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7107f04-6261-56fd-b06b-f7ada7db670c'', N''international'', N''club'', N''FC Haka Valkeakoski'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c3b63adf-366a-5ccc-92be-d597e432cf5a'', N''international'', N''club'', N''FC Honka Espoo'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''5575e09e-d236-536a-9218-ee5d23bf1ee4'', N''international'', N''club'', N''FC Ilves'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''41c04f9b-9905-5667-9e97-f44ab41c18cb'', N''international'', N''club'', N''FC Inter Turku'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4dc1bf64-0157-5487-92fb-b4f3311d1c7e'', N''international'', N''club'', N''FC Jazz'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''43438c3a-60f2-5d70-9c91-273f86a10951'', N''international'', N''club'', N''FC Jokerit (1999-2004)'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a86b291c-a1f1-5390-b72c-4e5d2fd13166'', N''international'', N''club'', N''FC Kuusysi'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6bf841fb-f049-561c-8460-32cca8ef35f5'', N''international'', N''club'', N''FC Lahti'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c539858-d6dc-5e7d-88f8-c99b1f1fa411'', N''international'', N''club'', N''FC Reipas Lahti'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''802d0cbf-ffd5-5272-86c6-ed6314cfcb86'', N''international'', N''club'', N''FF Jaro'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''abcef77a-4715-5f5b-a476-c87dc827d31b'', N''international'', N''national_team'', N''Finland'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ce99edfd-ed8b-543a-873c-6df93556422d'', N''international'', N''club'', N''Finnairin Palloilijat Helsinki (1965-1998)'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''442823e1-6c01-5e88-b768-62ac204ae399'', N''international'', N''club'', N''HIFK Helsinki'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''471b90ba-e867-57ca-a2d8-f7ee2144b6f5'', N''international'', N''club'', N''HJK Helsinki'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''902754d2-8cac-579d-8884-bc7603076a67'', N''international'', N''club'', N''HPS Helsinki'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b8b4d06-72a4-5b61-90bc-2eb8aa87118d'', N''international'', N''club'', N''IF Gnistan'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0c84981-6879-5314-a01f-510b17ae5dff'', N''international'', N''club'', N''IFK Mariehamn'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f94b27eb-0871-5245-8a25-7a4f6bda9fd4'', N''international'', N''club'', N''Ilves-Kissat Tampere'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b42b0e1-9c88-529e-bf47-dedbb6756782'', N''international'', N''club'', N''JIPPO Joensuu'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8c3b5237-e1c0-534d-a4f5-b8b01e340ce3'', N''international'', N''club'', N''JJK Jyväskylä'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''49603327-211b-5476-9001-813e9a7a0d42'', N''international'', N''club'', N''Järvenpään Palloseura'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3bfe1369-7ff1-5f94-b918-a5516d615810'', N''international'', N''club'', N''Klubi 04'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2dad2d14-c1b0-5a56-af23-5cba677ec743'', N''international'', N''club'', N''Koparit Kuopio (1931-1990)'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ae1034c0-2944-5e62-b1dd-aa03e28a2821'', N''international'', N''club'', N''KPV Kokkola'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''71f70d8c-3aa1-57f9-bd83-177bf5121c67'', N''international'', N''club'', N''KTP Kotka'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8c7091a-23eb-5428-a689-27b7e85706f6'', N''international'', N''club'', N''KuPS Kuopio'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a84fd5b-fd6d-53ab-b831-ccaa30a348ad'', N''international'', N''club'', N''KäPa'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f9b9a2fa-43ec-550b-bb41-0925b6ba2c9c'', N''international'', N''club'', N''Mikkelin Palloilijat'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''02b336cb-7de7-5852-ba26-5333a9e4231e'', N''international'', N''club'', N''Myllykosken Pallo -47'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e21c2e25-224e-5466-a420-aa6b6682fda0'', N''international'', N''club'', N''OPS Oulu'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6cdc09c8-1a22-5959-bdb0-3126d732421f'', N''international'', N''club'', N''Palloseura Kemi Kings'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a723524-fd0d-5c3e-922a-fee7949fba15'', N''international'', N''club'', N''PEPO Lappeenranta'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''146843b0-6cf4-5e23-818a-8ce978cf8577'', N''international'', N''club'', N''PK-35 Vantaa'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''61e536e2-2da0-53f7-b1b2-a3e043872909'', N''international'', N''club'', N''Rovaniemen Palloseura'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12c7fc8f-48e0-564e-ae80-a4e304059170'', N''international'', N''club'', N''Salon Palloilijat'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e54c23ec-f982-5deb-b720-a140602144af'', N''international'', N''club'', N''SJK Akatemia'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ad133078-e5ac-57c5-944c-5919ec627481'', N''international'', N''club'', N''SJK Seinäjoki'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''62f5f874-7ec1-5348-adc6-9d09fe6a1f70'', N''international'', N''club'', N''Tampere United'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dbfe8464-473d-5de6-bb94-290a7ded1171'', N''international'', N''club'', N''Tampereen Pallo-Veikot'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d132e8ec-47a3-528d-a839-126a21b4647b'', N''international'', N''club'', N''TPS Turku'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d38d9559-bc19-5660-b613-2a7d020554f2'', N''international'', N''club'', N''Vaasan Palloseura'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''884472c1-967d-511c-970b-0e839e4ca1fd'', N''international'', N''club'', N''Vasa IFK'', N''Finland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca3a8cca-867c-5147-9520-de4f26b635b9'', N''international'', N''club'', N''AC Ajaccio'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b0a9fdda-3efb-5b77-96da-2dff8e44ad80'', N''international'', N''club'', N''AC Arles-Avignon'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''710ec823-89db-5008-a9ba-4e3cc9094f1d'', N''international'', N''club'', N''AJ Auxerre'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ddb0e0d5-0db5-5d21-bc3b-8f2909fa917e'', N''international'', N''club'', N''Amiens SC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eb1800d2-04ab-5499-8b54-064a6181f459'', N''international'', N''club'', N''Angers SCO'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de07b4ab-1134-53cf-b2db-ea06655a4a52'', N''international'', N''club'', N''Angoulême-Soyaux Charente'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4ec21950-e699-5b83-b485-1eebbd744bd1'', N''international'', N''club'', N''AS Beauvais Oise'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''83aa38b5-aaf5-5093-8e2b-86be2a7f60da'', N''international'', N''club'', N''AS Béziers'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''082f88b8-80e0-57ba-9ab3-6fd50f95bff4'', N''international'', N''club'', N''AS Cannes'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d367aada-a7dc-5ea7-9612-4e981f0a4a17'', N''international'', N''club'', N''AS Nancy Lorraine'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4508c8d2-9857-5436-9218-153acb17ee91'', N''international'', N''club'', N''AS Saint-Priest'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ad061489-30f9-5e18-8243-71c4b8d17ce0'', N''international'', N''club'', N''AS Saint-Étienne'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''980316fb-f0fe-5578-95b9-b6d200768bdd'', N''international'', N''club'', N''ASOA Valence'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3d9b33c-7d6b-515a-8816-218702de2fdf'', N''international'', N''club'', N''Bourg-en-Bresse 01'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''25e9d107-2c42-5e9a-9169-09a6f286f3b3'', N''international'', N''club'', N''CA Bastia'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3fbbce31-1927-5767-80ee-891d6f9a4240'', N''international'', N''club'', N''Chamois Niortais FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e43163c-6cab-5555-b0a5-16ad6fba28cd'', N''international'', N''club'', N''Clermont Foot 63'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''63f17824-5cb5-506d-98b1-a05572fa3ab5'', N''international'', N''club'', N''CS Louhans-Cuiseaux'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''011cfa48-337b-5b95-af4b-c37aefb860ef'', N''international'', N''club'', N''CS Sedan-Ardennes'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c01e1560-405e-562e-9e59-7f6e3a252a2f'', N''international'', N''club'', N''Dijon FCO'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a73196ec-9375-5394-b235-1e0acbaf56fd'', N''international'', N''club'', N''EA Guingamp'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7eb46f75-31f3-5417-b650-a19d9068ce4f'', N''international'', N''club'', N''ES Troyes AC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7775b6a6-d3cf-5382-aaa9-c90a32b821c7'', N''international'', N''club'', N''FC Annecy'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f2785369-939f-5900-9514-70ad362719ff'', N''international'', N''club'', N''FC Chambly'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0d9d809-de3c-549c-9fd1-c66ae03dbc42'', N''international'', N''club'', N''FC Gueugnon'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cc5d1f75-3509-5283-ae31-8b15e5f6d0df'', N''international'', N''club'', N''FC Istres'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''faa2ecb4-4519-5214-b68c-9e4db4f6c0b5'', N''international'', N''club'', N''FC Libourne-Saint-Seurin'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5cc070cf-8dee-5e3b-9a9e-31fdef8819e7'', N''international'', N''club'', N''FC Lorient'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b3bae4b-cab4-5ad2-a5c1-48548eab4ad6'', N''international'', N''club'', N''FC Martigues'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2a7bb34-79b3-5500-adda-39d372ea8222'', N''international'', N''club'', N''FC Metz'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b833171-d9b1-5f15-b6b0-6920a65d4304'', N''international'', N''club'', N''FC Mulhouse'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9fbf317e-a9cc-57e7-8fd6-c75a01427103'', N''international'', N''club'', N''FC Nantes'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''35d52b47-ccb8-51a1-b4a3-7a2a2e25ab79'', N''international'', N''club'', N''FC Rouen'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8cfd32a0-3cc5-5e40-bb0d-791a652efec8'', N''international'', N''club'', N''FC Sochaux-Montbéliard'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b8b0aaf-c2b7-5bb5-9cf3-a38054a6cf84'', N''international'', N''club'', N''FC Sète'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''532a9081-1779-55a3-887a-3992fa3eb8a8'', N''international'', N''club'', N''FC Versailles'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''44945cd0-54d9-5889-aecf-a7ac9614b1aa'', N''international'', N''club'', N''FC Villefranche'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4ec39fb1-1688-584f-bcbb-aba79a39a79a'', N''international'', N''club'', N''FCO Charleville'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6ebd7ea1-0701-5725-8bd3-cde9b1a7b749'', N''international'', N''national_team'', N''France'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''105c3743-3e62-525d-b0ef-51ef43a85c49'', N''international'', N''club'', N''GFC Ajaccio'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''705f1582-8664-5a74-9351-03b1c884fc0b'', N''international'', N''club'', N''Girondins de Bordeaux'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ab6b3a37-c251-5fb0-bad8-b063511439ba'', N''international'', N''club'', N''GOAL FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''58052d78-1025-5079-a730-697ba94070e7'', N''international'', N''club'', N''Grenoble Foot 38'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7c02f057-eac7-5f28-91c8-616b90c8a9ca'', N''international'', N''club'', N''LB Châteauroux'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''0460c7d0-5e86-56d8-99be-5dd71c516bf4'', N''international'', N''club'', N''Le Havre AC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''40666fc3-ac10-54ec-9cca-3cf0acc186b7'', N''international'', N''club'', N''Le Mans FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cacbc0b3-7384-5b91-ae60-778c4a8867aa'', N''international'', N''club'', N''Le Puy'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''afb0f3ea-459d-524a-81a3-b52e3c21327c'', N''international'', N''club'', N''Lille OSC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96d9be9b-2cf5-585f-9108-55b50e521b9a'', N''international'', N''club'', N''Marignane GCB'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4783d653-5043-5709-9246-12ad0ab38bc8'', N''international'', N''club'', N''Montpellier HSC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9299e34b-8198-52de-8b0e-7a7ae3172018'', N''international'', N''club'', N''Nîmes Olympique'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6fe010d5-4295-53d2-bb99-94f7c243f4c9'', N''international'', N''club'', N''OGC Nice'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70bb4115-be1b-56d2-94b2-b0ec47f760c1'', N''international'', N''club'', N''Olympique de Marseille'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80ddd1a6-71ea-5d85-a921-dbde525fff71'', N''international'', N''club'', N''Olympique Lyonnais'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d73b0fea-611f-5822-a8ca-de34b690e6fb'', N''international'', N''club'', N''Paris FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c6b30942-6ce7-5af9-9150-2001aa00ea4f'', N''international'', N''club'', N''Paris Saint-Germain'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d1616013-6acf-5ab3-bab6-9421408f9c33'', N''international'', N''club'', N''Pau FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b3ee600-a1e3-5232-9550-a95ee5e8c856'', N''international'', N''club'', N''Perpignan FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e6b5637d-7d89-56ad-9dfe-8a24afad763f'', N''international'', N''club'', N''Racing Besançon'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ae5c9ff-5525-5a66-90ba-ab5ae0610a06'', N''international'', N''club'', N''Racing Club de France'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''41a42b93-074b-5960-8597-6cca0b67a925'', N''international'', N''club'', N''RC Lens'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f1388f89-3ceb-56e2-a334-3460a06691c4'', N''international'', N''club'', N''RC Strasbourg'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4bc2152c-396d-51f1-9a7f-3e96f096a998'', N''international'', N''club'', N''Red Star FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''26d61126-93b9-52ca-a064-d11d00f804f1'', N''international'', N''club'', N''Rodez AF'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4af12ebf-872b-59bc-b772-0bcdbcbea5bf'', N''international'', N''club'', N''SAS Épinal'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6359dba2-0c03-5cda-9d5b-073b89e13829'', N''international'', N''club'', N''SC Bastia'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5296bed-6857-5c04-81cb-8c3f13c3dbf9'', N''international'', N''club'', N''SO Cholet'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''da7ea4b2-ba22-558e-ad65-2af4e5fcc41c'', N''international'', N''club'', N''Sporting Toulon Var'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ab10f485-7e60-5092-aea4-62da6bd4fdc2'', N''international'', N''club'', N''Stade Brestois 29'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ba7b6c2f-c3ef-597a-affc-ef2749d604fe'', N''international'', N''club'', N''Stade Briochin'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a659c05-0a1a-5d57-9853-619dcda5d228'', N''international'', N''club'', N''Stade de Reims'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4110ee9b-fa55-5517-a5c9-157944ed1894'', N''international'', N''club'', N''Stade Lavallois'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a57191d9-208e-5e53-855f-bb8e3ef15443'', N''international'', N''club'', N''Stade Malherbe Caen'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9a4701d-745d-5478-ae75-311dc4fff71f'', N''international'', N''club'', N''Stade Rennais FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e5f9eb28-f335-5add-b9d4-397447409200'', N''international'', N''club'', N''Toulouse FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''204bf7b9-60dc-5360-8134-cf6683c595d2'', N''international'', N''club'', N''Tours FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d7364c5b-5d6f-56b5-ad9e-0708d6618fdf'', N''international'', N''club'', N''US Avranches'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''55c92691-9610-5539-8c3d-8b3eb9cebdc0'', N''international'', N''club'', N''US Boulogne'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''818530bd-b59f-58bf-91c4-d491c1b0e7ef'', N''international'', N''club'', N''US Concarneau'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''37e7bdce-2b46-513e-abb9-06db6d1c1278'', N''international'', N''club'', N''US Créteil'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ce44d8e8-088a-5d7a-a7e0-220e503e069d'', N''international'', N''club'', N''US Orléans'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e787f96d-eb5f-5d59-af17-d1d405d798fc'', N''international'', N''club'', N''US Quevilly-Rouen Métropole'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''48bfcf91-42f8-53fe-ada4-ac3221ac620d'', N''international'', N''club'', N''USL Dunkerque'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c215cd0-8bcb-513e-88fb-4ee9125ceea5'', N''international'', N''club'', N''Valenciennes FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''304e2bf6-23df-5157-a709-bddcc985f592'', N''international'', N''club'', N''Vannes OC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9be4387f-ce6a-5634-b4db-3da71db92696'', N''international'', N''club'', N''Wasquehal Foot'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''d2cefd0c-1bd5-5b9f-bc55-eb3ebfd260e1'', N''international'', N''club'', N''Évian TG FC'', N''France'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16f0ba90-bb37-5143-a329-4b87b6847a56'', N''international'', N''national_team'', N''Gabon'', N''Gabon'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18fc0240-e56d-53dc-981e-e723029dc66e'', N''international'', N''national_team'', N''Gambia'', N''Gambia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''20fc7659-6d4a-5e9f-a19c-41465adf8583'', N''international'', N''club'', N''FC Ameri Tbilisi (2002-2009)'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''57e0ae99-ef7e-50c6-ba16-de68ec233d59'', N''international'', N''club'', N''FC Dinamo Tbilisi'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d4d378d-cb06-5194-9ae6-eaf6bfe7ca13'', N''international'', N''club'', N''FC Iberia 1999 Tbilisi'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''752637f3-0d84-541b-8332-f8fd6cff0549'', N''international'', N''club'', N''FC Kolkheti Poti'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6dfd0459-3f33-59f3-827c-be5e9b7532a2'', N''international'', N''club'', N''FC Locomotive Tbilisi'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2e7820c-2d7f-577f-8dd4-97836adacb02'', N''international'', N''club'', N''FC Margveti Zestafoni (1990-2000)'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''35ae0735-fef7-54ba-a450-6b9562990af5'', N''international'', N''club'', N''FC Samgurali'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9db2edb6-6a21-5641-b79b-0667dc087aec'', N''international'', N''club'', N''FC Zestafoni'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9d451bb-68cb-5558-92d0-129174ac829b'', N''international'', N''national_team'', N''Georgia'', N''Georgia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''020572f6-6aea-50a9-ad45-dc28ef6996f8'', N''international'', N''club'', N''1. CfR Pforzheim'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''91216054-6649-55aa-a219-4364a295a9d8'', N''international'', N''club'', N''1. FC Düren'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5b5c597-54ec-5539-9842-e8e9324af74e'', N''international'', N''club'', N''1. FC Heidenheim'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''576b2796-d68a-5385-bac5-0bae98a37335'', N''international'', N''club'', N''1. FC Kaan-Marienborn'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''654f053b-19af-59b0-a95f-8e7bb62cbfa6'', N''international'', N''club'', N''1. FC Kaiserslautern'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''60f76de9-2271-5b67-9411-7cca56bc7f61'', N''international'', N''club'', N''1. FC Köln'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0fc3f47b-4219-5a94-bc5b-082fef533897'', N''international'', N''club'', N''1. FC Lok Stendal'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4f9a785d-6892-5322-b852-0096c9e34404'', N''international'', N''club'', N''1. FC Lokomotive Leipzig (1966-1991)'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''13fe558e-887b-5362-892c-2a941d29d22e'', N''international'', N''club'', N''1. FC Magdeburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''85b93e29-b286-5db0-baa7-d0744a579dcf'', N''international'', N''club'', N''1. FC Nürnberg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f5c3765b-39fd-55d1-9d50-7890afa37e4d'', N''international'', N''club'', N''1. FC Phönix Lübeck'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a93020e-a1c5-5271-b8ee-290e1de63b8b'', N''international'', N''club'', N''1. FC Saarbrücken'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''29006d71-fba5-50a3-9bb1-6cfee8b4cc9f'', N''international'', N''club'', N''1. FC Schweinfurt 05'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21ecf84c-8f0b-5cf9-af4d-d2730284559d'', N''international'', N''club'', N''1. FC Union Berlin'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12200db3-b279-5d68-b1e9-eeb289052d0a'', N''international'', N''club'', N''1. FSV Mainz 05'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''456654c7-a2b1-5f3b-94c9-2ff272473d56'', N''international'', N''club'', N''Alemannia Aachen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80036a05-6b08-52d0-a419-884fa2d83a46'', N''international'', N''club'', N''Arminia Bielefeld'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e998d5c5-073e-5d4f-8b8f-b2ba62c868f9'', N''international'', N''club'', N''Bayer 04 Leverkusen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f11599b4-6cfd-56c9-9b41-311cc03fd6f6'', N''international'', N''club'', N''Bayern München'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''488bb2fa-ea82-53ac-bfe8-0c159645cae6'', N''international'', N''club'', N''Berliner AK 07'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''460b3135-8239-5158-9f7f-5a67ca1dfb03'', N''international'', N''club'', N''BFC Dynamo Berlin'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d5d3214c-9c40-5202-b91d-8cfbd6ce6c3c'', N''international'', N''club'', N''BFC Preussen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''714a3bca-8e6f-59ba-82d5-1478aa87f73e'', N''international'', N''club'', N''Blau-Weiß 90 Berlin (-1992)'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''082d8b69-f0d6-582c-af68-931a1f62ffc8'', N''international'', N''club'', N''Bonner SC'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eae1a0fc-0cc1-565c-9e91-a7d38085e844'', N''international'', N''club'', N''Bor. Mönchengladbach'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''705bf633-bf52-5d9b-b7f0-38d2d366095e'', N''international'', N''club'', N''Borussia Dortmund'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e45d4b9b-5232-51f8-8606-dfb08fee0d86'', N''international'', N''club'', N''BSC Hastedt'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fc53e4bc-99e1-5fb4-bb46-b002db7f2b19'', N''international'', N''club'', N''BSG Chemie Leipzig'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''699964f2-4fd7-5412-8e3c-f83a73c896e6'', N''international'', N''club'', N''BSV Schwarz-Weiß Rehden'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c3a43f1e-3433-585d-898c-1299d86bdd68'', N''international'', N''club'', N''BSV SW Rehden'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''3015ed01-19d8-583e-832f-32210b5a4bbd'', N''international'', N''club'', N''BW Lohne'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''99c12ce9-0417-5352-90a5-de0d10c553b7'', N''international'', N''club'', N''Chemnitzer FC'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cc985c22-a8d1-544c-a9a6-9469acb26031'', N''international'', N''club'', N''Dynamo Dresden'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24dab5a3-9648-5816-bc97-28faba22b3ee'', N''international'', N''club'', N''Eintracht Braunschweig'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c9812e3e-a882-5591-be0c-6f8a70df0717'', N''international'', N''club'', N''Eintracht Frankfurt'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''61106942-319d-5dd4-868f-0c0f0b0133db'', N''international'', N''club'', N''Eintracht Norderstedt'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8ad6fa8c-231e-5160-a34f-aded3cb5cf0b'', N''international'', N''club'', N''Eintracht Trier'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fd90f09c-0655-5f5a-81af-16855cabd41d'', N''international'', N''club'', N''Energie Cottbus'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31f4a252-446b-5d4f-b614-01bd47c093e4'', N''international'', N''club'', N''FC 08 Homburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dbad0520-0b14-59e8-935e-b2a4e13a5a58'', N''international'', N''club'', N''FC 08 Villingen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''672e57a4-1f2b-5f63-bb29-cd9372bca4f9'', N''international'', N''club'', N''FC Augsburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b412d499-a37e-56d8-a552-1f47dcb6a67e'', N''international'', N''club'', N''FC Carl Zeiss Jena'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ae1ec4a6-e85f-5d8b-89dc-8d377a0f035e'', N''international'', N''club'', N''FC Einheit Wernigerode'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a6277d1-f1c3-58f1-91a2-db3c542b1056'', N''international'', N''club'', N''FC Eintracht Bamberg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1e4e8715-c730-5d69-a4c9-d629e61bd76c'', N''international'', N''club'', N''FC Erzgebirge Aue'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8583e3db-bcf3-5456-9bb2-0f0adbc383dc'', N''international'', N''club'', N''FC Gütersloh'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''108e81e2-6b0a-5914-b50f-3fdb3c57f878'', N''international'', N''club'', N''FC Ingolstadt 04'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''36ef8a71-3395-502e-a187-2f748b69feac'', N''international'', N''club'', N''FC Mecklenburg Schwerin'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf9e5c40-62ff-5197-8ec0-c18929381c32'', N''international'', N''club'', N''FC Rot-Weiß Erfurt'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f502838-1e2e-5162-a7e4-3eaabc69fc34'', N''international'', N''club'', N''FC Sachsen Leipzig (1990-2011)'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9603f43c-53f4-564b-8074-684971d8fabb'', N''international'', N''club'', N''FC Schalke 04'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7b42ece7-2c16-53aa-9997-d104a88c5162'', N''international'', N''club'', N''FC St. Pauli'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''43dd0b5e-df60-5160-bea1-ec4e268833d5'', N''international'', N''club'', N''FC Stahl Brandenburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''afbbd101-3abb-5898-a881-36f7799437be'', N''international'', N''club'', N''FC Teutonia 05'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''50e719f6-eaa5-55c4-bb8a-38fec39ac198'', N''international'', N''club'', N''FC Viktoria 1889 Berlin'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70ba071e-d6ea-598f-890d-717eeb9e749c'', N''international'', N''club'', N''FC Viktoria Köln'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''27fa6692-b976-511f-bead-bc7e4ec3aab5'', N''international'', N''club'', N''FFC Victoria 91'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8b794c69-c75e-5a33-8994-7cb0376bceb6'', N''international'', N''club'', N''Fortuna Düsseldorf'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8232da6d-4e31-5604-8980-2975a7fea6af'', N''international'', N''club'', N''Fortuna Köln'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b5b3884-4862-56ec-99e4-c9edf832eef6'', N''international'', N''club'', N''FSV Frankfurt'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8acf61b-2050-522a-99f3-6f1902f47aa1'', N''international'', N''club'', N''FSV Zwickau'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb17e0da-a001-5fea-b1af-96706daacad9'', N''international'', N''club'', N''FV Engers 07'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ff9367bb-d62e-5557-b4ec-4d18913169b2'', N''international'', N''club'', N''FV Ravensburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2f07c7b-79e4-5f78-8283-f06b97adcf72'', N''international'', N''club'', N''Germania Egestorf/Langreder'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''38d74718-8484-5b55-84ce-e9d8efd75184'', N''international'', N''national_team'', N''Germany'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc6a3423-010c-5c41-8258-756bd2d7c265'', N''international'', N''club'', N''Greifswalder FC'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9ea62a6a-412f-5b39-9490-728c3926aa9f'', N''international'', N''club'', N''Gütersloh'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1daa7373-8613-59da-a878-717a8e0f9265'', N''international'', N''club'', N''Hallescher FC'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4be72fbc-086b-53d6-9c26-27ae79768b89'', N''international'', N''club'', N''Hamburger SV'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a7ed1f3b-5e7c-5a23-8857-9fe695efb926'', N''international'', N''club'', N''Hannover 96'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72a31fcb-d593-5d51-b7dd-5077a2f43e8f'', N''international'', N''club'', N''Hansa Rostock'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''64cbf1bb-7d9f-5111-ab8a-1af40a46b6fc'', N''international'', N''club'', N''Hertha BSC'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''1aeff433-d070-56ae-8e46-a1bda704fd46'', N''international'', N''club'', N''Holstein Kiel'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4d3a0565-57d2-5df6-92c5-77c1b714e972'', N''international'', N''club'', N''Karlsruher SC'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7d0e6b0a-6c1b-5fc9-9e8c-c3dc1a93f6c5'', N''international'', N''club'', N''KFC Uerdingen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f45de275-562e-5d94-9755-5c75174339eb'', N''international'', N''club'', N''Kickers Offenbach'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''57e98122-0421-5af1-87ad-ea39becd0ae5'', N''international'', N''club'', N''KSV Baunatal'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c0a94c21-92f2-5da9-9b2d-2830b984fbc8'', N''international'', N''club'', N''KSV Hessen Kassel'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12e87b19-793d-5386-8906-909c685172dc'', N''international'', N''club'', N''LTS Bremerhaven'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''49dbe71c-685f-5df2-adbc-43d273e1ff1a'', N''international'', N''club'', N''Lüneburger SK Hansa'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''145a1229-c449-5f85-8e12-80016d91ccbf'', N''international'', N''club'', N''MSV Duisburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ee237da0-ce48-5e1b-b209-e1f8788768e0'', N''international'', N''club'', N''MTV Eintracht Celle'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''52e704ee-8cab-54a9-8396-eff58ccdcc07'', N''international'', N''club'', N''Preußen Münster'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''47023ac1-6129-5b0a-9505-6985060c23e9'', N''international'', N''club'', N''RB Leipzig'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c4d23df0-bf32-5f46-ac25-93b14db350be'', N''international'', N''club'', N''Rostocker FC'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a6799d2-f986-5f2a-ad9f-dc15a2851f25'', N''international'', N''club'', N''Rot Weiss Ahlen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''76f1ddc4-4acd-50de-87ab-2b0dec02d6a1'', N''international'', N''club'', N''Rot-Weiss Essen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d81f54eb-9aac-50d3-abff-abc996b4b9f7'', N''international'', N''club'', N''Rot-Weiß Koblenz'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ba01e21b-a977-52c4-baa6-c151fa564dc5'', N''international'', N''club'', N''Rot-Weiß Oberhausen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7ae7b173-62c9-5fda-bc0b-651869d169dd'', N''international'', N''club'', N''RSV Meinerzhagen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f6269c0-6526-5d33-902f-32b6a286f806'', N''international'', N''club'', N''SC Freiburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''36eedc1d-913c-56af-bb97-034c5462eb87'', N''international'', N''club'', N''SC Hauenstein'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1277086d-d235-5d82-9e99-b00c47c76ab7'', N''international'', N''club'', N''SC Paderborn 07'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e48a9316-8357-5cc5-8e00-c8a258651958'', N''international'', N''club'', N''SC Tasmania 1900 Berlin (-1973)'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''af11dc04-e95a-5de6-8e22-4ec78965ed23'', N''international'', N''club'', N''SC Verl'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a9c652a-8eb1-5e64-8525-ef7ab52102a9'', N''international'', N''club'', N''SC Weiche Flensburg 08'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8989061b-2637-53ac-83f6-2148561ab3b3'', N''international'', N''club'', N''SF Siegen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5aa46a6-1fc4-5d75-ae79-7891ec66fe87'', N''international'', N''club'', N''SG Großaspach'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''52ddc763-1380-593f-88cd-f09c245870e9'', N''international'', N''club'', N''SG Sachsen Leipzig (2011-2014)'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''af552174-9c13-506e-b851-54b0e3769967'', N''international'', N''club'', N''SG Wattenscheid 09'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3786f5f5-93c3-5922-a36a-7bb2445260f9'', N''international'', N''club'', N''SpVgg Bayreuth'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8aa579e5-2640-5189-a12e-860fe308f87b'', N''international'', N''club'', N''SpVgg Greuther Fürth'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b95fff1c-113e-5350-a72d-944e826f8a1d'', N''international'', N''club'', N''SpVgg Unterhaching'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1d762ca7-33c7-5e23-bb85-9c09ed77e06e'', N''international'', N''club'', N''SSV Jahn Regensburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8eaa84bf-7526-51c4-8fb2-dbfcd3b56301'', N''international'', N''club'', N''SSV Jeddeloh'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f689d47-ccde-52e2-9e8f-1acc40117e26'', N''international'', N''club'', N''SSV Reutlingen 05'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''51c8f37d-bc14-53ac-a7fd-f9fd2a556e8b'', N''international'', N''club'', N''SSV Ulm 1846'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2db104e-10ac-5551-8aa0-292faa425cfe'', N''international'', N''club'', N''Stuttgarter Kickers'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2bb856c3-fc2c-50bb-99e3-20bb85756f9f'', N''international'', N''club'', N''SV Atlas Delmenhorst'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8d899003-ea2b-55e9-b97b-1a7ec04eba88'', N''international'', N''club'', N''SV Babelsberg 03'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''03bdfb73-bad4-5d4a-a519-7f141b0fb19d'', N''international'', N''club'', N''SV Darmstadt 98'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0e38c724-f6fe-5f18-8c3d-ddbe65417922'', N''international'', N''club'', N''SV Meppen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''38d281a8-ce31-5efc-8b7d-26875e109308'', N''international'', N''club'', N''SV Oberachern'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8cf0e20e-1c67-564a-94bb-47335a1ad6a6'', N''international'', N''club'', N''SV Roßbach/Verscheid'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''62e511fe-6cf0-5284-9b10-75e2567c3a9e'', N''international'', N''club'', N''SV Rödinghausen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ae9226e-eff0-56f8-bbb6-f22a589f568f'', N''international'', N''club'', N''SV Sandhausen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cd1b0c7b-dcc9-5655-8596-25e818ac8e60'', N''international'', N''club'', N''SV Schott Jena'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a9fcef1f-a730-566b-9ae4-b38e4798891f'', N''international'', N''club'', N''SV Straelen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''89b1df49-701a-5801-b399-7b7d1fefe73c'', N''international'', N''club'', N''SV Todesfelde'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''68343bb4-060c-5f7a-9d41-fb3974c1b910'', N''international'', N''club'', N''SV Waldhof Mannheim'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7b27966-1282-5e13-8eed-cd9735daaf54'', N''international'', N''club'', N''SV Wehen Wiesbaden'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''be9e32c0-376c-5d65-8da4-9f4219e6d123'', N''international'', N''club'', N''Tennis Borussia Berlin'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c205fbf5-b233-543f-ac9d-700b78400452'', N''international'', N''club'', N''TSG 1899 Hoffenheim'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19373f8b-8384-592a-b259-4201931865d7'', N''international'', N''club'', N''TSG Balingen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2ef9ec4-74fb-55be-855e-4a28f275c9b3'', N''international'', N''club'', N''TSV 1860 München'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''54bc8bf1-b527-54e8-adb7-73704331fa58'', N''international'', N''club'', N''TSV 1860 Rosenheim'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f3dcb832-5709-5df9-8a8d-2aee390acc10'', N''international'', N''club'', N''TSV Schott Mainz'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aea063a8-8b8c-5aff-8d7d-b557e42c6c6f'', N''international'', N''club'', N''TSV Schwaben Augsburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''98f32698-13b6-525e-b5e8-fe89ea4795e0'', N''international'', N''club'', N''TSV Steinbach Haiger # based in Steinbach'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4d15c140-4d0d-5920-a3e6-02bdd736daec'', N''international'', N''club'', N''TuS Bersenbrück'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a2b3f00a-5355-5a57-941b-0de95eb2ac93'', N''international'', N''club'', N''TuS Dassendorf'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6c059f95-f927-527a-a02f-97d86d7f65a4'', N''international'', N''club'', N''TuS Koblenz'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fc26d623-8c4e-55d1-819f-ae17b52864fe'', N''international'', N''club'', N''Türkgücü München'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5827df5f-835d-5b19-adf9-2363ba5fa2b3'', N''international'', N''club'', N''Union Fürstenwalde'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6011bb4e-21d9-511d-9014-e9f18b89f793'', N''international'', N''club'', N''USC Paloma Hamburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19b550e0-8228-5bc3-a600-cf0512bb48bf'', N''international'', N''club'', N''VfB Borussia Neunkirchen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''576db420-22a6-5453-8539-99d8f73362da'', N''international'', N''club'', N''VfB Germania Halberstadt'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a9495eb3-2887-5266-a7cc-d52697dcae6e'', N''international'', N''club'', N''VfB Leipzig (-2004)'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a07e17d3-44a1-51d3-a66d-b76c792528c1'', N''international'', N''club'', N''VfB Lübeck'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a4eef203-e120-5c5f-9bbd-c3a1e2f34163'', N''international'', N''club'', N''VfB Oldenburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dba24cea-b243-5614-9d43-4beddbc64aa5'', N''international'', N''club'', N''VfB Stuttgart'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''045162c6-9321-53f5-b571-778baf810322'', N''international'', N''club'', N''VfL Bochum'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5f7a564-08f9-524f-849b-66ce8739fb3c'', N''international'', N''club'', N''VfL Oldenburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''32099e37-0844-527a-aaca-239ed9c5eb7f'', N''international'', N''club'', N''VfL Osnabrück'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ce7c2709-033f-5291-92be-b15be87450f5'', N''international'', N''club'', N''VfL Wolfsburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9137c1d-c553-5866-a3ec-2da06b3adbd6'', N''international'', N''club'', N''VfR Aalen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1603e512-821e-545e-ad3f-7694aec5b1ce'', N''international'', N''club'', N''VfR Mannheim'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a8c42410-9107-536f-bfc5-c24429c35e84'', N''international'', N''club'', N''VfR Neumünster'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''88385471-0b41-5566-b547-c60a50645f1f'', N''international'', N''club'', N''VfV Hildesheim'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf5ead1e-96f0-5bea-afca-faeb22cef48a'', N''international'', N''club'', N''Viktoria Aschaffenburg'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''89cade9d-5d03-5565-962c-3c0b2eab5e98'', N''international'', N''club'', N''VSG Altglienicke'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''361f74af-c1b4-5702-a271-a26af3015c66'', N''international'', N''club'', N''Wacker Burghausen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ed822e7e-8ae5-50ac-b970-c5c1c29e5e31'', N''international'', N''club'', N''Wacker Nordhausen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''63b39913-f53b-59d7-aec4-0ca968ea7674'', N''international'', N''club'', N''Werder Bremen'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a625eb98-0053-5edc-ad39-d7d1b1a26c0b'', N''international'', N''club'', N''Wormatia Worms'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''062dbd39-bb40-55fe-a2b1-29f388bdec58'', N''international'', N''club'', N''Wuppertaler SV'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''653f62e9-aea0-55f3-bc7a-e533fc000fef'', N''international'', N''club'', N''Würzburger Kickers'', N''Germany'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''17b0d19a-e3a2-5c5e-8917-7dae3c39ce2b'', N''international'', N''national_team'', N''Ghana'', N''Ghana'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''af6bcff7-8234-5c86-abda-bc5a388a30d3'', N''international'', N''national_team'', N''Gibraltar'', N''Gibraltar'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e6589a8b-9080-5463-bf1b-b9255ff0f3dc'', N''international'', N''club'', N''AE Kifisia FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d4ee271-c7db-5cd6-92ef-e1718fbf9562'', N''international'', N''club'', N''AE Larissa FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1f17c69b-e6a2-5e2f-ac5f-485f9efd5c1e'', N''international'', N''club'', N''AEK Athens FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e573a96a-1e0f-5569-b165-513b59d8fa4c'', N''international'', N''club'', N''AEL Kalloni FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b1313d2c-1e0e-5c4e-99ed-93edef3d3bbb'', N''international'', N''club'', N''AO Trikala 1963'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8e2ef411-30e8-5717-be8c-17a3e0b3d041'', N''international'', N''club'', N''APO Akratitos'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1fc9bc1d-2e34-57c3-be51-a12c5095f570'', N''international'', N''club'', N''Apollon Pontou FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''13658591-d756-5bc2-ab2a-fdb5dc0ad915'', N''international'', N''club'', N''Apollon Smyrnis FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d698c731-8097-5b77-941b-d0ca860baf7b'', N''international'', N''club'', N''Aris Thessaloniki FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3c22ab93-f9b0-5243-aac2-88fecf6e73b5'', N''international'', N''club'', N''Asteras Tripolis FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aed852b2-74da-5073-a7b8-33404b2b9c29'', N''international'', N''club'', N''Athinaikos AS FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''871c8476-4faf-54c3-b90e-30f7699c66e7'', N''international'', N''club'', N''Atromitos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f466563d-a3d3-5479-b9f1-412115b32a9b'', N''international'', N''club'', N''Chalkidona FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dbe887fb-acd7-54d0-934c-19ec1a42eba6'', N''international'', N''club'', N''Doxa Dramas FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72374f6a-fe07-58c1-868d-14d778b6aab9'', N''international'', N''club'', N''Edessaikos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5e53e15c-5943-5f62-9a51-d13be77b1bde'', N''international'', N''club'', N''Egaleo FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ed146ece-b958-59ed-b0d2-dc5aef0db0bc'', N''international'', N''club'', N''Ergotelis FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b01ae71-0d18-5256-b485-91f8845eaa9f'', N''international'', N''club'', N''Ethnikos Asteras FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''669f0c59-472a-53e4-bb48-f1508d7988c4'', N''international'', N''club'', N''Ethnikos Piraeus FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bbb94a86-c692-5093-a4d1-ef77a50d5b82'', N''international'', N''national_team'', N''Greece'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1d61bb39-f0b9-559e-8f69-a8a9ac6be0ba'', N''international'', N''club'', N''Ionikos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe445602-fe6e-59f3-8116-c225b07674f6'', N''international'', N''club'', N''Iraklis 1908 Thessaloniki FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9f45accf-0317-55f5-a90f-ec349e09c34c'', N''international'', N''club'', N''Kalamata FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0611f803-78fd-5ab0-abd6-8d5ef40b8fd7'', N''international'', N''club'', N''Kallithea FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73ab5c1d-2edf-573e-ae68-dfe8e967ff6f'', N''international'', N''club'', N''Kastoria FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e866bf70-aa49-585d-b93b-fbf7c7929a81'', N''international'', N''club'', N''Kavala FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1a2010d6-c800-5ab4-91d3-93a44bacfa51'', N''international'', N''club'', N''Kerkyra FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3eccc73d-58a6-58e4-b2c0-a427d489f03b'', N''international'', N''club'', N''Levadiakos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''580f54ad-4e71-572d-9c71-6477218e5d8b'', N''international'', N''club'', N''Niki Volou FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b0ec10d-02e4-5e11-ab05-f27850703708'', N''international'', N''club'', N''OFI Crete FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2dfb7f3c-f32c-5395-b20d-c0b46fb6608e'', N''international'', N''club'', N''Olympiacos Piraeus FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3a7bae5-132a-5e25-a461-e67c873cafc2'', N''international'', N''club'', N''Olympiacos Volou 1937 FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5d56e457-2c0b-520e-806b-129b50fb793c'', N''international'', N''club'', N''PAE Chania'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''45a7a689-891b-52c1-9689-6c5f4a624f13'', N''international'', N''club'', N''Panachaiki FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cd56aa18-0083-5997-9a79-3c5b97caec90'', N''international'', N''club'', N''Panathinaikos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f24b3fea-10d4-5411-bc9f-76c075b66b07'', N''international'', N''club'', N''Panelefsiniakos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''48250c77-723a-51d8-b06d-d2c0d1d6d5f4'', N''international'', N''club'', N''Panetolikos GFS'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ec092345-c2e9-5669-a303-603cf5d7bfd6'', N''international'', N''club'', N''Paniliakos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''418f9a67-ce62-52a4-968d-3d0d74f62657'', N''international'', N''club'', N''Panionios GSS'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''badd44f9-a905-5730-b480-b566fc793e51'', N''international'', N''club'', N''Panserraikos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7dd52ed4-c745-509c-89ee-ec7df0432f09'', N''international'', N''club'', N''Panthrakikos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c1b143f9-6573-57d9-aec8-4b3223266e74'', N''international'', N''club'', N''PAOK FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d5710b5c-e794-5872-86d7-3b4615ee6071'', N''international'', N''club'', N''PAS Giannina FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f3961e98-a3b7-5218-b7cd-52e1e1667b70'', N''international'', N''club'', N''PAS Lamia 1964'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fa9bdab9-fe16-53fd-a2c8-49f46c805256'', N''international'', N''club'', N''Platanias FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''62c61357-7525-5d0c-a55c-3f83646da229'', N''international'', N''club'', N''Proodeftiki FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f6850ceb-6260-59c8-82d5-b45e7c838d9f'', N''international'', N''club'', N''Thrasyvoulos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''710517e2-14b9-5661-a7da-b32c2d8401d2'', N''international'', N''club'', N''Trikala FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f01b8799-2d10-5b27-bf5e-00af5a948481'', N''international'', N''club'', N''Veria FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''617ff2c8-8acb-545a-ab1d-f3953578e5a9'', N''international'', N''club'', N''Volos FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb62a2ad-2622-53b8-b964-41d358da95d2'', N''international'', N''club'', N''Xanthi FC'', N''Greece'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e08bfa10-f277-5fd8-a02d-8483ae4e704e'', N''international'', N''national_team'', N''Grenada'', N''Grenada'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f513ed85-f7e5-5251-b5a5-a97507b5ff04'', N''international'', N''national_team'', N''Guam'', N''Guam'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f001bca-40db-5fcc-80b1-31bdac48c699'', N''international'', N''club'', N''Antigua GFC'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b2e3ebd-a16c-5f03-839b-f44a4f1ea78a'', N''international'', N''club'', N''CD Guastatoya'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18f40159-c81f-5303-86fe-4067f2acc9b6'', N''international'', N''club'', N''CD Malacateco'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''02da5e6c-de65-504e-b968-4c02d1f2b2f3'', N''international'', N''club'', N''Club Xelajú MC'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c4b4cbb7-ce8a-5da0-95c3-5d631f1ad13b'', N''international'', N''club'', N''Cobán Imperial'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7a505fd5-057d-5199-a928-999b50a43ce2'', N''international'', N''club'', N''Comunicaciones FC'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d10d8829-2175-5f6b-8add-139d241fe9e4'', N''international'', N''club'', N''CSD Municipal'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''00a7aefa-c0d7-50a3-b98a-a30a2c2dab0e'', N''international'', N''club'', N''Deportivo Iztapa'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e5ef3dd-2930-580a-a0be-a7e989b47b5e'', N''international'', N''club'', N''Deportivo Mixco'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''273a2d42-b6af-562e-9f8a-46b90b3d8aff'', N''international'', N''club'', N''Deportivo Sanarate'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''df9c402d-7a68-5f53-b196-8a7f0c7c43db'', N''international'', N''club'', N''Deportivo Siquinalá'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7308935f-6758-53d1-93c1-074e2c15abb0'', N''international'', N''national_team'', N''Guatemala'', N''Guatemala'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bd4849cd-075c-5cbb-b6b3-f98e0b4dfde9'', N''international'', N''national_team'', N''Guinea'', N''Guinea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''04b27a76-347a-5e4b-9a4c-a3deede6c1ca'', N''international'', N''national_team'', N''Guinea-Bissau'', N''Guinea-Bissau'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d4ca5acb-4356-517f-9966-fcb526865722'', N''international'', N''club'', N''Alpha United FC'', N''Guyana'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''db923e3d-087b-5bf9-89a4-ea24f934799d'', N''international'', N''national_team'', N''Guyana'', N''Guyana'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cfed8b58-ec3d-52c8-b2e7-fb840277fc33'', N''international'', N''national_team'', N''Haiti'', N''Haiti'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a6da775d-3d8d-5a87-86fe-7360a1617a76'', N''international'', N''club'', N''Tempête FC'', N''Haiti'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e87bce2c-a7c1-556e-8b1d-256c33a790f9'', N''international'', N''club'', N''Valencia FC'', N''Haiti'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''51db4207-4e04-5bca-9344-b89d26652963'', N''international'', N''club'', N''CD Marathón'', N''Honduras'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a6068238-8bf5-52db-a14a-730c5a4cf9b5'', N''international'', N''club'', N''CD Olimpia'', N''Honduras'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''204b6669-a995-55a4-b5d0-793291d06c2d'', N''international'', N''club'', N''CD Victoria'', N''Honduras'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96da7cc3-bb02-534e-813e-6efaec9dce3b'', N''international'', N''club'', N''FC Motagua'', N''Honduras'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''75960ab2-caed-5b17-9176-4648bd995d1b'', N''international'', N''national_team'', N''Honduras'', N''Honduras'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7a9478a9-833e-5228-81e0-15bd4eceeb64'', N''international'', N''club'', N''Real CD España'', N''Honduras'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''630ed9bc-c124-5a3b-a935-a33a24fc4f15'', N''international'', N''national_team'', N''Hong Kong'', N''Hong Kong'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f10ee7d5-bf95-5142-b9ee-527096338482'', N''international'', N''club'', N''Aqvital FC Csákvár'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ae8eaddc-7957-57f3-a184-8b31665ecdab'', N''international'', N''club'', N''BFC Siófok'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''fa1a4e8d-f181-5eac-b58d-daef86b60de6'', N''international'', N''club'', N''Budafoki MTE'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''35894cb5-5fa3-55bb-a6dc-e9de09d8c9b1'', N''international'', N''club'', N''Budapest Honvéd FC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e2c0d7c9-0119-523f-a4fd-22f1b4398fe5'', N''international'', N''club'', N''Budapesti VSC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9919380f-6019-57fb-9c4e-d19fc40236cc'', N''international'', N''club'', N''Budaörsi SC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d44445b6-78b2-50fc-8ffe-a9bcbe371a8a'', N''international'', N''club'', N''Békéscsaba 1912 Előre'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a41dd127-b89b-52e0-b768-95ce10776003'', N''international'', N''club'', N''Csepel SC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''631d6227-c7de-5748-81c7-38df528a1fc3'', N''international'', N''club'', N''Debreceni VSC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f2a15bd-43ce-5a79-9b13-11793da02408'', N''international'', N''club'', N''Diósgyőri VTK'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b8f802f-0644-59d9-916d-dde5c030e6ab'', N''international'', N''club'', N''Dunaújváros FC (1952-2009)'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''185e3871-df91-516f-99ce-15e464a78912'', N''international'', N''club'', N''FC Ajka'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b39eb544-9d14-5c33-aed7-08714ed398f2'', N''international'', N''club'', N''FC Dorogi'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b2c681ed-6f09-57ff-94e0-0cbc61270a49'', N''international'', N''club'', N''FC Sopron (1921-2008)'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''32bfdfe2-59ac-500f-ab93-d445a5d681d8'', N''international'', N''club'', N''FC Tatabánya'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d5384213-90e2-5252-afd8-356ee8ad33fe'', N''international'', N''club'', N''Ferencvárosi TC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''49fe5fbf-0452-5d77-9b22-ae92d92a69b9'', N''international'', N''club'', N''Gyirmót FC Győr'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3ec3919-3797-56b2-93af-05c59e944314'', N''international'', N''club'', N''Győri ETO FC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d65d6c8-13d9-5301-9430-d1fe40d74670'', N''international'', N''national_team'', N''Hungary'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a7060c7b-3de7-5fce-9e81-7b6eb2494852'', N''international'', N''club'', N''Kazincbarcikai SC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d49e3cb8-a6a7-51c8-8c53-7447742a4f86'', N''international'', N''club'', N''Kisvárda FC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f59cd8dc-228e-5544-b2bf-0704cdfd3eea'', N''international'', N''club'', N''Komlói Bányász SK'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f89344b3-da4b-5ad1-912c-e019fa3d95df'', N''international'', N''club'', N''Mezőkövesd Zsóry SE'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3cca08b8-36b5-5ef9-aa06-c82aa7b49d5d'', N''international'', N''club'', N''MTK Budapest'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e4e6c65b-500f-5f5f-b9ac-e6eeaa8946ca'', N''international'', N''club'', N''Nyíregyháza Spartacus'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5056986-4288-51ba-a561-9056d4ecc781'', N''international'', N''club'', N''Paksi SE'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e812385f-678f-5eae-94e0-bf2d8f4c019a'', N''international'', N''club'', N''Puskás Akadémia FC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ac2b74c1-c3e4-5190-9bc0-a871900cef24'', N''international'', N''club'', N''Pápai FC (1995-2015)'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4199fbef-849a-5338-8b2e-d008653e4d84'', N''international'', N''club'', N''Pécsi MFC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a12f13d7-b6ae-52cd-a2cf-d5eadc1abe6d'', N''international'', N''club'', N''Salgótarjáni BTC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0bc16a3-a329-58ad-b49e-5f9a9c93d1a9'', N''international'', N''club'', N''Soroksár SC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3bb133ca-9aec-56dc-b490-c103b80cae4a'', N''international'', N''club'', N''Szeged-Csanád Grosics Akadémia'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''02c6f236-639b-5842-9622-48c5c398be77'', N''international'', N''club'', N''Szolnoki MÁV FC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''59bd4e23-32d8-539f-aa47-661d74b36e94'', N''international'', N''club'', N''Szombathelyi Haladás'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''30c01b9e-f49b-502e-94c6-24f72229ef06'', N''international'', N''club'', N''Vasas FC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d068ad1c-2af8-5e4b-b71e-98b0463dfb59'', N''international'', N''club'', N''Vasas SC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c9ba5a35-ebff-52d8-9551-ae9cbd498b71'', N''international'', N''club'', N''Vác FC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''28ba51a2-3634-5753-81a3-ec96cf981029'', N''international'', N''club'', N''Zalaegerszegi TE'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7eee698d-75a3-5b63-961d-c4304a8aaee5'', N''international'', N''club'', N''Újpest FC'', N''Hungary'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cda7c004-474e-54ca-b9f4-d28100a600c2'', N''international'', N''club'', N''Breiðablik'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4eb22931-f7dc-5c6b-91e2-9347e5818c98'', N''international'', N''club'', N''Dalvík/Reynir'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b9ea2a8c-4dac-5c2f-ab99-d6f7b8d757c2'', N''international'', N''club'', N''FH Hafnarfjörður'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''28fe3c83-bd15-57f8-9dcd-5cf9b707e6d4'', N''international'', N''club'', N''Fjölnir Reykjavík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''563ff5f1-466b-575b-be96-7b07443e1f4f'', N''international'', N''club'', N''Fram Reykjavík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''93cc4265-f251-545c-a469-d5dff8112dd8'', N''international'', N''club'', N''Fylkir Reykjavik'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a6dc252e-05e7-5612-bbea-5d253c16a44e'', N''international'', N''club'', N''Grindavík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''97455efb-2a5b-5c61-be51-0ee5da5ea3c8'', N''international'', N''club'', N''Grótta'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7082538b-a193-578d-9579-7be37e10d277'', N''international'', N''club'', N''HK Kópavogs'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80a1b7f5-033e-53c4-b0ef-95ab5e76aaf6'', N''international'', N''national_team'', N''Iceland'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9f8cbc7-967f-53a7-8ed1-0cc72e39f32f'', N''international'', N''club'', N''KA Akureyri'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1ab06557-e35b-50e2-9f10-f9099829f0be'', N''international'', N''club'', N''Keflavík ÍF'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f9fdfce0-17bb-5fa2-af01-1bd09c072acd'', N''international'', N''club'', N''Knattspyrnufélag Fjallabyggðar'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b23b866f-983d-5460-ab3c-21759b587073'', N''international'', N''club'', N''KR Reykjavík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8862e57-8f38-5509-bf1a-f998303e0758'', N''international'', N''club'', N''Leiknir Reykjavík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6dd15e76-75f4-5364-9adb-e91ad86f43cc'', N''international'', N''club'', N''Stjarnan'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''60cd6a1a-5c6f-52cf-9816-f3dbd442b215'', N''international'', N''club'', N''Throttur Reykjavik'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bdeaf924-3fba-5abc-935d-d952dbe455c6'', N''international'', N''club'', N''Thór Akureyri'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3cd26485-11a4-5482-b03e-4e5d9777b920'', N''international'', N''club'', N''UMF Afturelding'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b25363d-18e9-5471-bafd-95e3e6814eeb'', N''international'', N''club'', N''UMF Njarðvík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''41868ad3-84db-5c07-8e98-8023c3867613'', N''international'', N''club'', N''Valur Reykjavík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''09aa5f74-229d-5093-9921-5d03c296952a'', N''international'', N''club'', N''Víkingur Reykjavík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3639e5d9-bbc1-52bd-8b80-da8b0475982d'', N''international'', N''club'', N''ÍA Akranes'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b25e0119-bf5a-51aa-a6c7-21469265391d'', N''international'', N''club'', N''ÍBV Vestmannaeyjar'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3a9987a4-9e4d-5fd1-b1d7-f94d0e9f124f'', N''international'', N''club'', N''ÍR Reykjavík'', N''Iceland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''97d76735-5428-5e80-bc87-d1503daed6c5'', N''international'', N''national_team'', N''India'', N''India'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''79dcf07f-c764-5248-baec-6505aa207116'', N''international'', N''national_team'', N''Indonesia'', N''Indonesia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''45d658c0-86c7-5bdb-bcea-6a3ec5f367b0'', N''international'', N''national_team'', N''Iran'', N''Iran'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''98a005b7-5558-5204-9ed3-bc5d5f72f8ee'', N''international'', N''club'', N''Persepolis FC'', N''Iran'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80e691bc-f531-5138-998f-4b7a07a5be04'', N''international'', N''national_team'', N''Iraq'', N''Iraq'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cbbcebc6-96b5-5d56-8e58-edf7de7eb4e0'', N''international'', N''club'', N''Athlone Town AFC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8337e7f0-42c0-51f1-a083-d382b72fdff6'', N''international'', N''club'', N''Bohemian FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''225ac4bf-95fb-55a1-beb4-7b4c942261c6'', N''international'', N''club'', N''Bray Wanderers FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d602d053-e9d5-5487-a048-ebb76844d86b'', N''international'', N''club'', N''Cabinteely FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f0e22b4b-3b7a-59a5-9a48-025e0e96ef0f'', N''international'', N''club'', N''Cobh Ramblers FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb4dd88f-8b50-5fa8-b347-c23d0c88fcda'', N''international'', N''club'', N''Cork Celtic FC (1951-1979)'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1cf9b9a1-f2e7-533c-9b21-a21460e02021'', N''international'', N''club'', N''Cork City FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''05a8bde2-a5d0-566a-8a58-cd678c32923c'', N''international'', N''club'', N''Cork Hibernians FC (1957-1976)'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ccf0a43-e423-536e-986b-eda8f058d871'', N''international'', N''club'', N''Drogheda United FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a2eed99-0a9f-57eb-995b-ae7095a8a31f'', N''international'', N''club'', N''Drumcondra FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f2dbba8e-c440-5421-901a-8117ff927955'', N''international'', N''club'', N''Dublin City FC (1999-2006)'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''14ff0658-aefc-56a9-8a90-194fbd4574b9'', N''international'', N''club'', N''Dundalk FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24923001-7705-5abf-8798-0f63098ad29a'', N''international'', N''club'', N''Finn Harps FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit))');
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] OFF;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] ON;
    EXEC(N'INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''1e09791c-d7fb-5e31-a80d-446e527fdcc1'', N''international'', N''club'', N''Galway United FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''62e9115c-25fd-56b7-9af5-6ad4ef5292a3'', N''international'', N''club'', N''Kerry FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''82ecf5d3-53b0-5b02-913e-8a453cfb6405'', N''international'', N''club'', N''Limerick FC (1937-2020)'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e5bd7a2a-02b2-5778-a8eb-68b90c83cb3d'', N''international'', N''club'', N''Longford Town FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0de1c8fc-9420-5f1e-99e0-8e83aa93c51f'', N''international'', N''club'', N''Shamrock Rovers FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b6bb173-a518-52e3-8d33-6341c31fb57f'', N''international'', N''club'', N''Shelbourne FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3d17376-f452-50ea-9193-6f4e4b405d57'', N''international'', N''club'', N''Sligo Rovers FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1440add0-e434-5abe-9711-5ce7000bda35'', N''international'', N''club'', N''St Patrick''''s Athletic FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3df2c8bc-1f5d-5a3a-a94a-7380ac350565'', N''international'', N''club'', N''Treaty United'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6753c5d6-bd67-5b4d-9f62-c34dcc1292da'', N''international'', N''club'', N''University College Dublin AFC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c68e7049-8215-5a3f-865f-225889dcb355'', N''international'', N''club'', N''Waterford FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''17f4418f-85d0-5143-8c56-867d7bb5fd89'', N''international'', N''club'', N''Wexford FC'', N''Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''065e6119-4f82-50d5-878c-cf016191d85e'', N''international'', N''club'', N''Beitar Jerusalem FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3b49357-7f67-5628-be3e-6bd3152d5b2e'', N''international'', N''club'', N''Beitar Tel Aviv Bat Yam FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ec1ee907-d54b-5e1b-bd49-bf1e6a363a32'', N''international'', N''club'', N''Bnei Sakhnin FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''62060168-2eaa-5e01-98a6-898165047668'', N''international'', N''club'', N''FC Ashdod'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4cee4ccf-8496-5daa-8283-25d5db1f5bbd'', N''international'', N''club'', N''FC Kafr Qasim'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b4087dd4-b3ee-5180-b1a3-00c06ada0aa8'', N''international'', N''club'', N''Hapoel Acre FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7d6f0f76-7b50-5179-9646-bf953841247c'', N''international'', N''club'', N''Hapoel Afula FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2fcc7708-206d-5032-9838-2f696139b85e'', N''international'', N''club'', N''Hapoel Ashkelon FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72a0e31a-bb22-59dd-a4b4-55ccb5def8c9'', N''international'', N''club'', N''Hapoel Beer-Sheva FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80d5dae8-8dc8-59d8-9db1-3b07bc584bf2'', N''international'', N''club'', N''Hapoel Bnei Lod FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''936f15aa-b64b-56c6-871b-4484327069f4'', N''international'', N''club'', N''Hapoel Hadera FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e1d333ba-8284-5b0a-a3e0-c724cb55e43c'', N''international'', N''club'', N''Hapoel Herzliya'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dc413df9-1659-5493-9a58-f87911b69e42'', N''international'', N''club'', N''Hapoel Iksal'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2610a8a7-3ca7-59c3-88d0-6bedcaee5b34'', N''international'', N''club'', N''Hapoel Jerusalem'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fa278d7b-f516-5d5c-9be8-ad6507c9ddaf'', N''international'', N''club'', N''Hapoel Kfar Shalem'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''89ce0019-c4f4-5171-8af3-7ff7576c7843'', N''international'', N''club'', N''Hapoel Marmorek'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1ec890c3-47ea-59a6-a1b9-685efefcd292'', N''international'', N''club'', N''Hapoel Nof HaGalil FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb290bf5-a8e8-5e75-81d9-c1d0fa2a1c1d'', N''international'', N''club'', N''Hapoel Petah Tikva FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''47f9cee8-22b5-51c5-a19e-0ac7daa2ada1'', N''international'', N''club'', N''Hapoel Ra''''anana AFC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cedc7bc0-ecf6-5319-8678-6d990f40caa5'', N''international'', N''club'', N''Hapoel Ramat Gan Giv''''atayim FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b99eafa-0cfa-5078-8509-fa7eeb0c5ad4'', N''international'', N''club'', N''Hapoel Ramat HaSharon FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0aacc1d-015a-5803-b9a1-8a5d50a9224f'', N''international'', N''club'', N''Hapoel Rishon LeZion FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d9cfc42-c2e6-5bf2-bf8b-60dee25c5c21'', N''international'', N''club'', N''Hapoel Umm al-Fahm FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b919f883-8232-5762-a3f9-526208f88112'', N''international'', N''club'', N''Ihud Bnei Shefa-''''Amr'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b3c73c7-fe21-58a7-a6e0-3dd5471b5d6e'', N''international'', N''club'', N''Ironi Tiberias'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4ca4e7c3-68d4-5abb-8a19-8ab5dcf45ba5'', N''international'', N''national_team'', N''Israel'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8ca7ea74-6ddc-5224-be9f-01599a258ebc'', N''international'', N''club'', N''Maccabi Ahi Nazareth FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ae6ba530-adbe-585d-bb9e-5ab2d47069e2'', N''international'', N''club'', N''Maccabi Bnei'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b4a2873-4bc8-5876-8489-9399fa034ea5'', N''international'', N''club'', N''Maccabi Herzliya'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b235db4-a3a3-59c6-b09d-a0c0540e61f1'', N''international'', N''club'', N''Maccabi Ironi Ashdod'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''6c376c6a-945a-5680-acc7-41ea44da9876'', N''international'', N''club'', N''Maccabi Ironi Kiryat Ata'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''602f15bb-f275-5e6a-8a56-3d595fc6cea3'', N''international'', N''club'', N''Maccabi Jaffa'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''05ba8002-be62-5189-b57e-ba66cd6292d4'', N''international'', N''club'', N''Maccabi Kabilio Jaffa'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0f715d62-43c3-5773-b028-195c9f5bedff'', N''international'', N''club'', N''Maccabi Petah Tikva FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a9c71ca7-11d1-5b1c-8f68-62f1b4f7e35e'', N''international'', N''club'', N''Maccabi Yavne'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a6773c60-eed5-5015-a551-d4498fa5b0d8'', N''international'', N''club'', N''MS Dimona'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6cf7c701-e322-5d95-b909-fc450e0af52e'', N''international'', N''club'', N''MS Kafr Qasim'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a6b1d33e-9159-53ab-876f-cc8618fee0e4'', N''international'', N''club'', N''Sektzia Nes Tziona FC'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d5af71e-65dc-54ca-9f23-d2d92c4fd2ba'', N''international'', N''club'', N''Tzeirei Kafr Kanna'', N''Israel'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''87ed5eb2-4b9a-5f10-b43b-d8aa24103030'', N''international'', N''club'', N''AC Ancona'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a058f184-8c9c-5db3-b11f-230c8a230311'', N''international'', N''club'', N''AC Cesena (1940-2018)'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''340cd5bd-c202-5879-b5ce-f164ecefe8f4'', N''international'', N''club'', N''AC Chievo Verona'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a12fc38a-161a-5523-8a50-57dd889a0941'', N''international'', N''club'', N''AC Milan'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''00e1861c-6af3-5deb-a9dd-15b109b1f991'', N''international'', N''club'', N''AC Monza'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8e3e1b6b-a8ee-55e7-998d-ae1eed520b98'', N''international'', N''club'', N''AC Perugia'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''45ef399b-bad4-52cc-a40b-c17b0bf77a95'', N''international'', N''club'', N''AC Pisa'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cd3316f7-6abd-504d-81df-278180e61448'', N''international'', N''club'', N''AC Reggiana'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f84eb13f-1c5d-5d99-8970-6e08dc7f654c'', N''international'', N''club'', N''AC Renate'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0cce44b1-6708-584b-ad57-38c4eab47534'', N''international'', N''club'', N''ACD Treviso'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''047ffa57-a3ee-5a87-a11b-9ece094571df'', N''international'', N''club'', N''ACF Fiorentina'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''95dd24ef-b323-56b0-968c-17b0b6200568'', N''international'', N''club'', N''ACR Messina SSD'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2ffa2927-ee8d-5035-9192-5e8b421daec8'', N''international'', N''club'', N''Alessandria'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1d85e366-9acb-5320-8852-949f36e2d124'', N''international'', N''club'', N''AS Gubbio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8aa6293b-68e5-55bf-871e-484d066f6cdd'', N''international'', N''club'', N''AS Livorno Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d85959f0-f29b-58b7-b2dc-2c0bf208a17a'', N''international'', N''club'', N''AS Lucchese Libertas'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ae0a1d92-fe7c-5391-a175-7cd49a0733de'', N''international'', N''club'', N''AS Roma'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7ece37f-a035-5c55-a0f0-a235c79abc85'', N''international'', N''club'', N''Ascoli'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b5ba4d7-65d1-53b0-b5b4-2a8f0e3b684e'', N''international'', N''club'', N''ASD Castel di Sangro'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1a21a7d9-98c6-5057-8c15-83ad7e002f70'', N''international'', N''club'', N''ASD Nocerina'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9440ad37-ca45-5f7e-b787-d36a63ee50f1'', N''international'', N''club'', N''ASD Savoia'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0e62d557-0fca-5670-b1e8-4a9a2655358e'', N''international'', N''club'', N''ASD US Grosseto'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31edc5a6-d584-58d4-94e1-168df788602d'', N''international'', N''club'', N''ASD Virtus Bergamo'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3b34e437-f03e-5ef9-9e95-e0cae919a75a'', N''international'', N''club'', N''Atalanta Bergamo'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a6ea1d3-c5f9-52f2-859d-ab88b8e8518a'', N''international'', N''club'', N''Avellino'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80beab17-985f-5afa-b83c-edb9ec5cc4a2'', N''international'', N''club'', N''Bari'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''95813a6b-9897-52bd-89c4-887fb740fca0'', N''international'', N''club'', N''Benevento Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''10835911-604c-5129-bba4-e2737fc8977a'', N''international'', N''club'', N''Bologna FC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d726b8e1-48b1-50da-9cff-a571b9fe2aea'', N''international'', N''club'', N''Brescia Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''253c7c3d-cf06-57df-ac99-28a2b39b2022'', N''international'', N''club'', N''Cagliari Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d470fb6e-8cba-509b-a137-eb27d6305b69'', N''international'', N''club'', N''Calcio Catania'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2677b389-a958-56e8-bb3b-cf7278bcaa4f'', N''international'', N''club'', N''Calcio Foggia 1920'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5c4299c8-a620-5665-aaef-9f8e3917baa1'', N''international'', N''club'', N''Calcio Lecco'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''12c8584e-ca0e-5aa9-b271-31f4f389804e'', N''international'', N''club'', N''Calcio Padova'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''378236cf-c7c8-50af-aaca-2484e2d85f87'', N''international'', N''club'', N''Carpi'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a715bf40-c192-5590-806f-3a0ddeacd0e2'', N''international'', N''club'', N''Carrarese Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ba8a67cb-bf08-53f9-831d-a6a086b1ce69'', N''international'', N''club'', N''Cittadella'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ad08b20e-ce90-58e0-8b53-76964c92b4f5'', N''international'', N''club'', N''Como 1907'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0e0c382-82ba-504c-9f6c-b8e858c13ff8'', N''international'', N''club'', N''Cosenza Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1bad80e7-b56b-560b-94dc-76d314bf2074'', N''international'', N''club'', N''Empoli FC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf9215b9-f9be-5fc5-9c74-c8a3712e51a8'', N''international'', N''club'', N''FC Crotone'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7ecb2a5c-45ec-5aba-9b1d-bc215e98cf01'', N''international'', N''club'', N''FC Internazionale Milano'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4e8702d6-d1e0-5770-a0c2-9034545b1a8f'', N''international'', N''club'', N''FC Südtirol'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''20dc41da-e01d-50b9-a49b-4829f5d1784d'', N''international'', N''club'', N''Feralpisalò'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4f86c91c-d08f-5159-a0aa-361651b26132'', N''international'', N''club'', N''Frosinone Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24c86098-205f-5ede-9974-2dbc8e8b1a24'', N''international'', N''club'', N''Gallipoli Football SSD'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a2a05eba-9832-5e05-923e-62b8aac6e824'', N''international'', N''club'', N''Genoa CFC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cc077276-3c1d-5c20-a58a-3f8583f9d343'', N''international'', N''club'', N''Giana Erminio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d0872ea-dec5-50f3-9cdc-6d2c2e2012bc'', N''international'', N''club'', N''Hellas Verona'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3b6ae4c-0b20-507b-bb76-1d03f5caac09'', N''international'', N''national_team'', N''Italy'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e6e04026-0022-579d-b4e1-3eaa46fe9f26'', N''international'', N''club'', N''Juventus'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ecf8562f-3e48-52cd-a49c-ec5b16b789b1'', N''international'', N''club'', N''LR Vicenza Virtus'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b2f65ca-4ca0-544a-8830-a5393424f022'', N''international'', N''club'', N''Mantova SSD'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b48be45-2b0c-5b07-9819-04080c826be0'', N''international'', N''club'', N''MC Fermana FC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de8f1600-9b36-5d5d-a395-3596afa2246e'', N''international'', N''club'', N''Modena FC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8e6eef6d-fa1d-548b-a8a1-481a1d2e16cd'', N''international'', N''club'', N''Novara'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5acafe5f-a5e6-51a7-9f63-eb24b2fa619f'', N''international'', N''club'', N''Paganese Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4cf1fac1-deb1-53bd-a3c4-89ab3b08fe98'', N''international'', N''club'', N''Palermo FC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ae3f9148-8df3-58d8-8467-8e9c33371b42'', N''international'', N''club'', N''Parma Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c66d0baf-7497-59fd-9587-82d33d06b375'', N''international'', N''club'', N''Pescara'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d04d0902-7c67-59c0-b092-a9ef4e6b773e'', N''international'', N''club'', N''Piacenza Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7bb5a96d-a2b6-551b-a66a-15bb64e03d67'', N''international'', N''club'', N''Pontedera'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aff8fc9d-3ef2-555b-a528-6200809e02be'', N''international'', N''club'', N''Pordenone Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c53b206-4d21-5338-b8bf-7a0ab8705e82'', N''international'', N''club'', N''Portogruaro Calcio ASD'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d20cecd2-7575-588d-8673-00e3f83cded1'', N''international'', N''club'', N''Potenza Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ae54c33-eccc-52a3-a6e1-cccdaca6c025'', N''international'', N''club'', N''Pro Patria'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''74df562a-732b-5bd0-81ed-b1ac95ac6837'', N''international'', N''club'', N''Pro Vercelli'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''13404d21-457b-53c5-913d-53704a649b67'', N''international'', N''club'', N''Ravenna FC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7a50eb25-2b1c-5c01-821f-c979a3a6c099'', N''international'', N''club'', N''Reggina 1914'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fb18ca26-1f20-5757-80d2-494785bee625'', N''international'', N''club'', N''Rimini FC SSD'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fff15f8c-1e19-5c6a-8665-f0c721494c20'', N''international'', N''club'', N''Salernitana'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''78459636-4ca2-5b83-af17-a1d94c26dbbb'', N''international'', N''club'', N''Sambenedettese'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c1c65e13-01cd-54f9-b167-cd8a8291c89e'', N''international'', N''club'', N''SPAL Ferrara'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''37d1ec83-5d1f-5981-9e0d-33cfa63d8d08'', N''international'', N''club'', N''Spezia Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0859f01b-eb11-5f12-b027-a37866e2b44c'', N''international'', N''club'', N''SS Arezzo'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''7b24de96-9a86-5ae2-af00-c7553d703890'', N''international'', N''club'', N''SS Fidelis Andria'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a8e4a55-4cc3-5d13-9b67-7e5e693b6996'', N''international'', N''club'', N''SS Juve Stabia'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9ee03d85-5e93-5507-8939-e7f65ea29b93'', N''international'', N''club'', N''SS Lazio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a2678883-78d0-5c42-9d1c-ec310aa171fd'', N''international'', N''club'', N''SS Robur Siena'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9e195b0d-5108-53b0-8e38-2fc8eae6b4c4'', N''international'', N''club'', N''SSC Napoli'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf9be5ef-cd38-5a46-ab2c-c14fee239245'', N''international'', N''club'', N''SSD Latina Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e2c26085-58bb-5def-b217-74159006da7d'', N''international'', N''club'', N''Ternana'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b5577af-1d0a-5cb9-914f-fa90473f4fa3'', N''international'', N''club'', N''Torino FC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d69cb97-f0cc-5e39-9dc9-73c9bdd58542'', N''international'', N''club'', N''Trapani Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0ecfa781-a470-51e3-9f7f-90da96d6f05d'', N''international'', N''club'', N''UC Sampdoria'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c1d2d87-1689-5d4b-8919-43e955775f09'', N''international'', N''club'', N''Udinese Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a19aca6-bcc4-5518-8943-7fe449a70f34'', N''international'', N''club'', N''Unione Calcio Albinoleffe'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80e5f316-3305-5598-a2a4-ed6345bb53ca'', N''international'', N''club'', N''Urbs Reggina'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''30b908e7-4b0f-59ff-9f22-0947bbe02722'', N''international'', N''club'', N''US Anconitana ASD'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''380ee1b3-01fb-55b4-ad64-46d5788115cb'', N''international'', N''club'', N''US Catanzaro'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c1f994c6-6686-570d-8d06-235c0d5070b0'', N''international'', N''club'', N''US Cremonese'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''77917df3-78aa-5734-8af3-72ff8e91f900'', N''international'', N''club'', N''US Lecce'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d841f2a9-6cc1-5ae8-9a36-a2234ccffda0'', N''international'', N''club'', N''US Pistoiese'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7fd8db05-e5c9-5eaa-bbff-e388a4fbe828'', N''international'', N''club'', N''US Sassuolo Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1cd2f6b0-4839-53fb-b48c-75072bd46144'', N''international'', N''club'', N''US Triestina Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6c64d3c7-8d10-5e83-8b78-0951e7df5ff7'', N''international'', N''club'', N''Varese Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''68d412f1-c321-5ddb-b8b2-da5824ba5677'', N''international'', N''club'', N''Venezia FC'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c0ed7420-43f9-5afa-bbd0-25f86f30a58f'', N''international'', N''club'', N''Vibonese Calcio'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01a50815-4ee4-5dd7-9cec-8d3602428445'', N''international'', N''club'', N''Virtus Entella'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3877e0eb-ab90-5722-b9cd-19fb2087b317'', N''international'', N''club'', N''Virtus Lanciano'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e29dbad9-d29b-5599-92e5-ff0091d82e94'', N''international'', N''club'', N''Vis Pesaro 1898'', N''Italy'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''53976249-e009-56d4-ac64-3b799ae9625c'', N''international'', N''national_team'', N''Ivory Coast'', N''Ivory Coast'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d619db23-5243-51f1-98e9-aa438b9b71bb'', N''international'', N''club'', N''Arnett Gardens'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''043f93a4-911f-5b21-8762-c2c8e96a7899'', N''international'', N''club'', N''Cavalier'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb19a684-c757-5e6f-accc-4c5dda38a8fa'', N''international'', N''club'', N''Dunbeholden'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a7e3d65-9f96-52b5-ba80-ad0d9f3b66ec'', N''international'', N''club'', N''Harbour View'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ceff962-eff8-540a-b42f-a19613cc69e7'', N''international'', N''club'', N''Humble Lion'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73bc4b5e-0509-5b32-9396-1be3bfd4e817'', N''international'', N''national_team'', N''Jamaica'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''33f72dcd-e394-535f-bbbb-7973d4694cb5'', N''international'', N''club'', N''Lime Hall Academy'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9b08c54-ad5f-5e40-981f-c7e41967eda8'', N''international'', N''club'', N''Molynes United'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e70a4698-3ec7-573d-bee8-7afc62502cd1'', N''international'', N''club'', N''Montego Bay United'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e4399230-02b3-50eb-abed-21a834e85f3e'', N''international'', N''club'', N''Mount Pleasant Football Academy'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c657e22-cb09-59be-a9db-c600d9a3da04'', N''international'', N''club'', N''Portmore United'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f0315b75-3313-5c68-af87-2497ca7f4343'', N''international'', N''club'', N''Tivoli Gardens'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e13e13f7-7883-5d22-97b9-6bb7754cb3b1'', N''international'', N''club'', N''Treasure Beach'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d33428b6-2a75-56db-b8a0-99a884ca6dac'', N''international'', N''club'', N''Vere United'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''50f6e891-3537-5d2b-b995-cb9a8d83965a'', N''international'', N''club'', N''Waterhouse'', N''Jamaica'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''4934fca1-781f-53e2-a66f-798adf70bf73'', N''international'', N''club'', N''AC Nagano Parceiro'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2628f080-444d-53f9-a301-673244d519fd'', N''international'', N''club'', N''Albirex Niigata'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9ea8c41-08cb-5ffe-8d53-6379e6aa2c7c'', N''international'', N''club'', N''Avispa Fukuoka'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0feb808e-ccc3-529e-b824-f21c60a0cef0'', N''international'', N''club'', N''Blaublitz Akita'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1b1eb26c-ddc0-5768-8cae-667a4d5e1ad2'', N''international'', N''club'', N''Cerezo Osaka'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73fb1113-8ed2-562e-8fb9-6daa7214d784'', N''international'', N''club'', N''Ehime FC'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''51014818-1835-56e0-b52f-5e899f72a573'', N''international'', N''club'', N''Fagiano Okayama'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''92a441cf-622f-5989-b99d-725dbc921181'', N''international'', N''club'', N''FC Gifu'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1e4ea92c-4765-5c2b-bc36-e1fca13e97e2'', N''international'', N''club'', N''FC Ryukyu'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''673c0977-d2d4-528a-875e-08336cf481e1'', N''international'', N''club'', N''FC Tokyo'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c20a2fc3-6c94-561f-8dc8-f4dcdb5e888a'', N''international'', N''club'', N''Fujieda MYFC'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d772d3e9-eb63-5ef8-954b-51615aef1443'', N''international'', N''club'', N''Gamba Osaka'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2c03a202-4a84-57b8-ac38-69ed855d053e'', N''international'', N''club'', N''Giravanz Kitakyushu'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''db2efad6-95ff-5ea9-b2a3-23b5b84cce6f'', N''international'', N''club'', N''Hokkaido Consadole Sapporo'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eb6155b5-3dd8-5c01-acd3-ba150a72256f'', N''international'', N''club'', N''Honda FC'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2cb2f60a-7feb-57d1-9d7c-f75c86cc88f2'', N''international'', N''club'', N''Iwaki FC'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''87059247-74d0-5e20-927c-1d267f0e33ef'', N''international'', N''club'', N''Iwate Grulla Morioka'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''83fc0838-db26-5c25-b0b2-d769ca3807c3'', N''international'', N''national_team'', N''Japan'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4bd69a49-e078-5eb6-b8ce-5356d2ce92dc'', N''international'', N''club'', N''JEF United Chiba'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b2cd7b3e-abfe-5126-91be-05e9b46e995d'', N''international'', N''club'', N''Júbilo Iwata'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7d59ffc9-f862-5e85-b8ae-fbae40e44028'', N''international'', N''club'', N''Kagoshima United'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19cf6d89-7e45-5f36-b503-e6f30c2cf959'', N''international'', N''club'', N''Kashiwa Reysol'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''845ace1d-079f-5c75-80fe-9b2eae440f35'', N''international'', N''club'', N''Kawasaki Frontale'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1e5ce0df-2bce-5496-955d-35ae67adbbd5'', N''international'', N''club'', N''Kyoto Sanga'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''770e5b81-9219-5045-8a6e-ce9be5f7caaa'', N''international'', N''club'', N''Machida Zelvia'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b221c2bf-ccd2-56c2-8a9e-aa0d76975262'', N''international'', N''club'', N''Matsumoto Yamaga'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''943c099c-3df0-580c-85e5-33aef3db7674'', N''international'', N''club'', N''Mito HollyHock'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''388e80fd-1885-550d-8630-4f6b73ca22f4'', N''international'', N''club'', N''Nagoya Grampus'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''32518a28-5950-5713-9fbc-230c24d038ca'', N''international'', N''club'', N''Omiya Ardija'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2af0e662-b0cc-557d-ae83-bc6f459ff1d6'', N''international'', N''club'', N''Renofa Yamaguchi'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''775778ae-164c-5296-8774-39464b141999'', N''international'', N''club'', N''Roasso Kumamoto'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d890448-ea50-556a-8467-cd5180a101ef'', N''international'', N''club'', N''Sagan Tosu'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''318a8623-72be-5cd8-884a-403df056e4c6'', N''international'', N''club'', N''Sanfrecce Hiroshima'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c6aae698-4557-53e9-9bdb-6cc5d539e557'', N''international'', N''club'', N''Shimizu S-Pulse'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''479cbfae-b8a5-5625-90ca-9e8becb503e9'', N''international'', N''club'', N''Tegevajaro Miyazaki'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7d09a981-e801-573c-b3c6-eb5f4922ff62'', N''international'', N''club'', N''Thespa Gunma'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9cb811cc-8002-5840-b977-28354623ddb2'', N''international'', N''club'', N''Tochigi SC'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70868b56-b0df-5399-9171-eb550dc2906b'', N''international'', N''club'', N''Tokyo Verdy'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fdb3e03e-6c89-5baf-9cc8-88e1bbd1c3ad'', N''international'', N''club'', N''Urawa Red Diamonds'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''79e43464-cc8c-53ab-a45c-82404f26f301'', N''international'', N''club'', N''Vegalta Sendai'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e54332b3-4311-53e8-826c-c3fe1713e887'', N''international'', N''club'', N''Yokohama F. Marinos'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f709213a-9f09-5a32-a7f8-3b2c30c9490f'', N''international'', N''club'', N''Yokohama FC'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''f3f93eb2-bd40-528e-b2b1-f0617d325333'', N''international'', N''club'', N''Zweigen Kanazawa'', N''Japan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''645d00e9-64de-5804-8e80-33299238724c'', N''international'', N''national_team'', N''Jordan'', N''Jordan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b7205a2f-27e8-584a-8b5d-f023699c2aa3'', N''international'', N''club'', N''FC Alma-Ata (2000-2008)'', N''Kazakhstan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4e206377-1b67-520f-98d4-8098ce1d821b'', N''international'', N''club'', N''FC Astana'', N''Kazakhstan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a7380ce-f251-53b3-a75c-bfbe800385d0'', N''international'', N''club'', N''FC Kairat Almaty'', N''Kazakhstan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''28b7e4fd-9cd5-582d-b21e-98e772c0031f'', N''international'', N''club'', N''FC Kaysar Kyzylorda'', N''Kazakhstan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b8d5645-3490-5a71-8a43-4f69c87bd2a4'', N''international'', N''national_team'', N''Kazakhstan'', N''Kazakhstan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e37567a2-c592-5199-abc4-92880f6c40e6'', N''international'', N''national_team'', N''Kenya'', N''Kenya'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c9eaa337-158e-5b09-a313-89e435bc3be7'', N''international'', N''club'', N''FC Ballkani'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6413c5d0-ff4a-51b4-90ee-d8991f2bed2f'', N''international'', N''club'', N''FC Prishtina'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''377ebf01-b22a-5654-aff8-6a3167af400d'', N''international'', N''club'', N''FC Suhareka'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''09c3ab56-8811-5511-a81d-caee3dccc31b'', N''international'', N''club'', N''Flamurtari Prishtina'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a054cd6-de6c-5457-b072-244c9e19e618'', N''international'', N''club'', N''KF Drita'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dfa6c5be-3761-5a05-8415-294df76fc1de'', N''international'', N''club'', N''KF Dukagjini'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''54355735-d54a-5f52-87f2-42effa492d6e'', N''international'', N''club'', N''KF Malisheva'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bd066367-1a93-5db6-9f10-eefa4b5b62ea'', N''international'', N''club'', N''KF Trepça''''89'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f17121c-1a53-5c55-9546-9b09e3222683'', N''international'', N''national_team'', N''Kosovo'', N''Kosovo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0816c06b-d863-574f-8bc9-b803b7fc834d'', N''international'', N''national_team'', N''Kuwait'', N''Kuwait'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1a3c23f5-9de4-56c7-9de6-a64210e3b9d3'', N''international'', N''national_team'', N''Kyrgyzstan'', N''Kyrgyzstan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c81f0210-566c-57a4-bf58-3c0b76b37438'', N''international'', N''national_team'', N''Laos'', N''Laos'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''45b6b361-2555-5a0c-8a25-63a6dbc2eaaa'', N''international'', N''national_team'', N''Latvia'', N''Latvia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''831de518-f98d-5572-8789-a3aa2ca43a52'', N''international'', N''club'', N''BFC Daugavpils'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''edb1b04a-91f5-5108-ad1f-f091ea5f1fb3'', N''international'', N''club'', N''FC Daugava Daugavpils'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''432a772e-6749-534e-a8e8-f969b705131b'', N''international'', N''club'', N''FC Daugava Rīga (2003-2015)'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c901959e-414e-58fc-8322-73fbffa16798'', N''international'', N''club'', N''FK Jelgava'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''191d1378-0159-5641-aac9-b17cfa2df948'', N''international'', N''club'', N''FK Liepāja'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7ba2bc87-34ed-5097-972e-ac7cf64776cb'', N''international'', N''club'', N''FK LU/Daugava (1979-2000)'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0196558-fd6d-5341-bd1f-dcd80f89e6af'', N''international'', N''club'', N''FK RFS'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cfa40e90-6eeb-5165-ba3c-7b30035f4774'', N''international'', N''club'', N''FK Spartaks Jūrmala'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4508eab7-3e52-50a1-8524-44b72395c11b'', N''international'', N''club'', N''FK Tukums 2000'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c1a814cc-9a41-5f51-a7a3-b653e44aef0f'', N''international'', N''club'', N''FK Valmiera'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''97db985b-16e0-58e5-9e82-d61768f7da6f'', N''international'', N''club'', N''FK Ventspils'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a953809a-ce6a-53c5-98b6-02e5cc7531d7'', N''international'', N''club'', N''FS Jelgava'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7b601985-f9c6-55c1-92b6-306a61dfd673'', N''international'', N''club'', N''FS METTA'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cab4f9bf-40fc-5a56-a700-69556a0706ea'', N''international'', N''club'', N''Grobiņas SC'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''50c3e73b-f9e1-5818-9f7f-a0ac220be669'', N''international'', N''club'', N''Rīga FC'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''36d2ff89-5ffc-5e08-895c-41df605ad4e3'', N''international'', N''club'', N''SK Liepājas Metalurgs'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eb539d47-7913-51ab-9367-876fca488ee8'', N''international'', N''club'', N''Skonto FC (1991-2006)'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5d48d5e3-4c44-5d20-9b8c-d21f83d7875c'', N''international'', N''club'', N''Valmiera FC'', N''Latvija'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''255bfd3e-d002-53b4-94ea-27c4e0c21482'', N''international'', N''national_team'', N''Lebanon'', N''Lebanon'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cbefde13-6f72-5ab7-a9f5-8f52de1d7402'', N''international'', N''national_team'', N''Lesotho'', N''Lesotho'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0089c74-93c3-5b15-9c95-64cc15abd031'', N''international'', N''national_team'', N''Liberia'', N''Liberia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''cdc0d522-6d0c-5af1-8a44-5fc9ad810e7b'', N''international'', N''national_team'', N''Libya'', N''Libya'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21955337-4d08-5974-b5dd-9343861fd264'', N''international'', N''club'', N''FC USV Eschen/Mauren ### check if plays in swiss leagues (3rd league promotion - if yes'', N''Liechtenstein'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8c00fa52-e413-5f9a-a88b-b78ab5f64d1d'', N''international'', N''club'', N''FC Vaduz'', N''Liechtenstein'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7531c7ba-e517-5222-880c-b3e81390d531'', N''international'', N''national_team'', N''Liechtenstein'', N''Liechtenstein'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f383f561-2bc3-5c1d-a396-0008fe6c82e6'', N''international'', N''club'', N''DFK Dainava'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7aa90cb8-cf15-53cc-8f3a-e91823ec0fcd'', N''international'', N''club'', N''FA Šiauliai'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''058ed5b2-e298-52d5-bda7-7d0bad2e2259'', N''international'', N''club'', N''FBK Kaunas'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a2cf70f8-0375-56c2-8003-f71fce0dc8a5'', N''international'', N''club'', N''FC Džiugas'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e39e38a4-3985-5de3-9268-f7871f9b05c1'', N''international'', N''club'', N''FC Hegelmann'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d2bf562c-ef62-5ece-b437-f75de01dad82'', N''international'', N''club'', N''FC Stumbras'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8b3bc0b7-64c8-5092-924d-f9d0c04cb945'', N''international'', N''club'', N''FC Šiauliai (1995-2016)'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f8dbb23d-a454-50aa-82ef-d777dc2f653d'', N''international'', N''club'', N''FK Inkaras Kaunas (1937-2003)'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''120a9e11-dac3-5adf-b531-0ad3e1218bb6'', N''international'', N''club'', N''FK Kareda Kaunas (1935-2003)'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c48a4d93-1db1-5efe-a5b7-b3ac472cadca'', N''international'', N''club'', N''FK Kauno Žalgiris'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01e116f2-36d2-5523-afc7-ca6025ca36cb'', N''international'', N''club'', N''FK Mažeikiai'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''be7bd5cb-d404-5eb2-ab65-c42dcb53f176'', N''international'', N''club'', N''FK Riteriai'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1fe05aa0-943d-5eab-b6cb-2f8cb9dab486'', N''international'', N''club'', N''FK Sūduva'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12a53d0c-015c-5da4-ba78-df0747ab8486'', N''international'', N''club'', N''FK TransINVEST'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4ac0d60f-a071-54ae-bca8-f77a38932f30'', N''international'', N''national_team'', N''Lithuania'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''49fd91c9-45b1-5353-bc80-e452bc8cdffa'', N''international'', N''club'', N''VMFD Žalgiris'', N''Lithuania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''130e2053-a40a-51b3-a5be-76645bd3e2d6'', N''international'', N''club'', N''CS Fola Esch'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9607e53c-4a87-5047-a94d-c9c4a2fea341'', N''international'', N''club'', N''CS Grevenmacher'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d696ed1d-dcd7-5d5b-aea8-a29570dfdb01'', N''international'', N''club'', N''CS Pétange (1910-2015)'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9fb8bfc-2564-50eb-a13c-fff5ae159f6e'', N''international'', N''club'', N''F91 Dudelange'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''daa51cfe-2150-5732-b00d-dfaf9f90cd86'', N''international'', N''club'', N''FC Aris Bonnevoie (-2001)'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7643d0c7-40d2-5233-9afc-26623754edb5'', N''international'', N''club'', N''FC Avenir Beggen'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6c243a84-bef2-5a3c-b464-fab629c81385'', N''international'', N''club'', N''FC Blue Boys Muhlenbach'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''220058ff-7c61-5dcf-82e6-3c999861f684'', N''international'', N''club'', N''FC Differdange 03'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cdd7663f-234f-52dd-993e-f60d16f5e2a9'', N''international'', N''club'', N''FC Etzella Ettelbruck'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f63e1dfe-41af-5382-a99a-bd797aa00878'', N''international'', N''club'', N''FC Mondercange'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''90c1c4b7-8d58-5b90-9496-2bf5bb9740e7'', N''international'', N''club'', N''FC Progrès Niederkorn'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b1a21e2d-7731-5b9f-ac1f-8a8f00b8f6ae'', N''international'', N''club'', N''FC Rodange 91'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f6036384-bb25-558b-a97b-431a10404884'', N''international'', N''club'', N''FC Swift Hesperange'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0c21cc7-98ff-5e86-9334-80774587bfee'', N''international'', N''club'', N''FC UNA Strassen'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96f1c847-25db-52fc-9d30-f559ca3a6530'', N''international'', N''club'', N''FC Union Titus Pétange'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c299b086-5184-55b9-aa34-07c0ec1687d2'', N''international'', N''club'', N''FC Victoria Rosport'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b09f12b7-d6a8-5673-a65c-f69bb5529fc5'', N''international'', N''club'', N''FC Wiltz 71'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''407fc904-efd9-5bba-b670-54ce89d62235'', N''international'', N''club'', N''Jeunesse d''''Esch'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''27b1bb64-9f04-598d-9a8d-5ee6091738ad'', N''international'', N''national_team'', N''Luxembourg'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a73ad3c3-1289-559e-86fc-c59870d016f7'', N''international'', N''club'', N''Racing FC Union Lëtzebuerg'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''174afa3f-95d7-52b4-a3f1-d02c1eb6896e'', N''international'', N''club'', N''Red Boys Differdange (1907-2003)'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''91eae1b2-cdb2-5ce1-9418-063fddb438d8'', N''international'', N''club'', N''RM Hamm Benfica'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''2c940db1-bd07-5e80-b024-c81b97221340'', N''international'', N''club'', N''SC Bettembourg'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''06542b02-7b71-55e3-91d0-fe698dfb7928'', N''international'', N''club'', N''Spora Luxemburg (1923-2005)'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''316c0830-c03e-516a-8522-82c5fcbdfd4a'', N''international'', N''club'', N''Stade Dudelange (1913-1991)'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8bb36043-728b-5d99-90fe-b02dbce8721f'', N''international'', N''club'', N''UN Käerjéng 97'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9b34178-e229-5f0c-998c-b8dbbe0b1f5d'', N''international'', N''club'', N''Union Luxembourg (1925-2005)'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5bfbe936-1d79-516e-a46b-b2b8d9aac545'', N''international'', N''club'', N''US Hostert'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7240c7e2-49bc-5ff9-9084-bd8efe54e852'', N''international'', N''club'', N''US Mondorf-les-Bains'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''933a6a10-8463-5a49-8352-688347551042'', N''international'', N''club'', N''US Rumelange'', N''Luxembourg'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b9ae1132-711c-5ae8-b788-c63fe307297a'', N''international'', N''national_team'', N''Macau'', N''Macau'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''85999155-cc18-5133-9bec-abbe7963fa17'', N''international'', N''club'', N''Brera Strumica'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''681903e7-8b7e-5852-a946-1f4497cd8cad'', N''international'', N''club'', N''FC Struga'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a744d08d-703f-51aa-a539-05d86ec40e8e'', N''international'', N''club'', N''FK Bashkimi Kumanovo (1947-2008)'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3d3b2bac-fd3e-505c-86a6-76e1d89624fe'', N''international'', N''club'', N''FK Belasica'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31766e90-5b35-5746-8267-bca90ef39de6'', N''international'', N''club'', N''FK Cementarnica 55'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e73ac1a7-b725-58a6-8d68-8c212b6002c6'', N''international'', N''club'', N''FK Makedonija Skopje'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ad1c857d-6f1f-5606-accf-c89be75a05a7'', N''international'', N''club'', N''FK Metalurg Skopje'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e7b7bdd2-ccd1-521f-ab18-669fccd61c67'', N''international'', N''club'', N''FK Pobeda'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8cf3d6f7-d9f5-551c-8c29-af57beb8c699'', N''international'', N''club'', N''FK Rabotnički'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb30c330-bb0a-54c2-91e7-8e440a5f199c'', N''international'', N''club'', N''FK Sileks'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''27269344-8650-58c5-bb40-b86fbdbac2cd'', N''international'', N''club'', N''FK Vardar'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5323b8b-eeef-5441-9aa4-bd2e4ec0279b'', N''international'', N''club'', N''GFK Tikvesh 1930'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5439e09e-6c68-5c2b-8579-6607179aab99'', N''international'', N''club'', N''KF Besa Dobërdoll'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b62d6798-8183-5d2d-afda-494f079ed792'', N''international'', N''club'', N''KF Gostivari'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''69d67627-80da-5230-bf2c-016aeaefbd2c'', N''international'', N''club'', N''KF Shkupi'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7bc58861-ea22-51c7-84e5-85aa9460dc87'', N''international'', N''club'', N''Sloga Jugomagnat Skopje (1927-2009)'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f336af2-1cea-59a5-81d8-260e012ae3b7'', N''international'', N''club'', N''Voska Sport'', N''Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''95eb9aa4-b5cb-582b-85a0-ed7608bc361a'', N''international'', N''national_team'', N''Madagascar'', N''Madagascar'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''305d2f88-57ff-5136-a8ef-fa7fa528c3f8'', N''international'', N''national_team'', N''Malawi'', N''Malawi'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3caed54-010c-5383-990b-7eabdb32d939'', N''international'', N''national_team'', N''Malaysia'', N''Malaysia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9c6b8eb-2026-5f63-9b60-3383465007c8'', N''international'', N''national_team'', N''Maldives'', N''Maldives'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0baabd8-bdb2-5887-a2df-c9a97245dd8c'', N''international'', N''national_team'', N''Mali'', N''Mali'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d30a940c-2ae2-55f8-ba2c-a800199a89d0'', N''international'', N''national_team'', N''Malta'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c3f7eea9-470c-59c5-8481-ba1f671ec865'', N''international'', N''club'', N''Marsa FC'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f083ff6-2412-5f27-90d0-f85f4e9afe1a'', N''international'', N''club'', N''Marsaxlokk FC'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0f471c09-59fe-51ae-beba-2c09e44fc29a'', N''international'', N''club'', N''Melita FC'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''14a8d316-4680-5faf-b1f9-2dca66a5f28a'', N''international'', N''club'', N''Naxxar Lions FC'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''994be518-8702-5bc7-8e4a-e9ad5bb0800b'', N''international'', N''club'', N''Rabat Ajax'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dd0ea402-8194-5735-9836-b362ee8acaab'', N''international'', N''club'', N''Sliema Wanderers FC'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb463a39-3a13-564a-9f42-0d42bd183395'', N''international'', N''club'', N''St. Patrick FC Żabbar'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fc8049ea-f6fa-5711-aa65-cae6a82e7ccb'', N''international'', N''club'', N''Valletta FC'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24f73795-d032-5560-845b-a17dac32a696'', N''international'', N''club'', N''Żurrieq FC'', N''Malta'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b081bf3c-6b18-5c40-b1b2-edbaf6ac8185'', N''international'', N''national_team'', N''Mauritania'', N''Mauritania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''90b77aee-f132-51e2-bfd5-c3fc3c3145f1'', N''international'', N''national_team'', N''Mauritius'', N''Mauritius'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3b741ecc-70f3-521c-82d1-6a0de89e4593'', N''international'', N''club'', N''Alebrijes de Oaxaca'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b10c04fc-0a54-5c4a-99a8-ac5ce5552669'', N''international'', N''club'', N''Altamira'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0d9183d-bea4-57bd-8bea-30708838be63'', N''international'', N''club'', N''Atlante FC'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8b682626-929f-53b9-bb78-46519b11e591'', N''international'', N''club'', N''Atlético Morelia'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''614f67a5-1aae-5470-af28-f894034969d0'', N''international'', N''club'', N''Atlético San Luis'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7313b84a-859a-575a-847c-f9227492b8ea'', N''international'', N''club'', N''Cafetaleros de Chiapas'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a962acfb-fb17-5962-8029-bddf4192a452'', N''international'', N''club'', N''Cancún FC'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ec7f8f68-e49d-5145-b4c0-c2b619ab0340'', N''international'', N''club'', N''CD Guadalajara Chivas'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fd9c6ed6-d0b3-5158-85fe-17253753e2a0'', N''international'', N''club'', N''CD Tapatío'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9393faf3-e649-567d-b9a0-92541f154a70'', N''international'', N''club'', N''Celaya'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d34e6b88-071c-51e9-a854-b608e2be3698'', N''international'', N''club'', N''CF Monterrey'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cd66b07d-73f5-51d1-bf80-91c287aa2680'', N''international'', N''club'', N''CF Pachuca'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''08f6d184-b272-5d6b-a6d0-6571ea3c6c21'', N''international'', N''club'', N''Cimarrones de Sonora'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''735b642d-e8ba-5e23-ae61-9c9d8be42bdc'', N''international'', N''club'', N''Club América'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e88e31fe-af5b-50ea-8c0f-11bfaeeeaf15'', N''international'', N''club'', N''Club Atlas'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c5f27b3-77dc-5a6b-9eaf-750f461b6bd4'', N''international'', N''club'', N''Club Atlético La Paz'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''82dc4a75-1123-5f83-a2c7-eb10d39145b6'', N''international'', N''club'', N''Club León'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b8a5bf8-dbc4-59da-85ce-721ba7b63101'', N''international'', N''club'', N''Club Necaxa'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aee99819-c9ce-52c4-943a-d42c2ed92b77'', N''international'', N''club'', N''Club Puebla'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6e83d545-8c66-5882-bb02-28e00203f145'', N''international'', N''club'', N''Club Tijuana'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d56bbe0f-a664-56b5-8be5-7feabb243df6'', N''international'', N''club'', N''Correcaminos'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d8f92476-6bc9-5410-8a75-2f8405374374'', N''international'', N''club'', N''Cruz Azul'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''194f3cce-90b9-510f-a41d-fe27ba51bc28'', N''international'', N''club'', N''Cruz Azul Hidalgo'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''20885063-5c22-5041-a269-7ec590d8996e'', N''international'', N''club'', N''Delfines'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b37db529-1519-549a-8dc3-dbc2b2c6ccd8'', N''international'', N''club'', N''Deportivo Toluca FC'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a6e4f6e-912e-5b89-a5fd-125c7b9d16c4'', N''international'', N''club'', N''Dorados Sinaloa'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca58cc30-04ca-5d6d-899a-3611f1b6ca90'', N''international'', N''club'', N''Estudiantes UAG'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e3dd6d3-d1e3-55ef-b6ec-29dfe585be53'', N''international'', N''club'', N''FC Juárez'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b31e7059-aa1e-5d2d-9ff3-88ea0fe06cf4'', N''international'', N''club'', N''Galeana'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de6ea492-c55c-5bca-b20e-d5cd99807fc9'', N''international'', N''club'', N''Indios de Ciudad Juarez (2005-2011)'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96f1c784-a2e9-53e1-ad00-6347aff9458f'', N''international'', N''club'', N''Jaguares Chiapas'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c94f6c27-f75f-5041-8478-2af96cd9b02d'', N''international'', N''club'', N''Leones Negros U. de G.'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1a908f54-8aeb-54cb-8e1a-619361839ad8'', N''international'', N''club'', N''Lobos BUAP'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f3c90c42-4a5f-54a2-a70b-d9c3ba25831c'', N''international'', N''club'', N''Mazatlán FC'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b174294b-fa19-578c-9f43-5838d8c94aa1'', N''international'', N''national_team'', N''Mexico'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bd966f35-b1b6-52ea-866f-6f7046b9af59'', N''international'', N''club'', N''Mineros Zacatecas'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''59a8ec89-6d64-5257-837f-0b96895942df'', N''international'', N''club'', N''Mérida'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b07c74fd-df91-5431-b2f1-588232c51768'', N''international'', N''club'', N''Potros UAEM'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3fedd326-269d-550a-84a9-4dbc68893410'', N''international'', N''club'', N''Pumas UNAM'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3455bb7-04dc-52e6-83ad-b9f3c8488184'', N''international'', N''club'', N''Querétaro FC'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9ed5ba1b-84c1-5b21-87de-981377fea0e3'', N''international'', N''club'', N''San Luis FC (1957-2013)'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''a4fa53b3-d4ab-5b50-9912-8175a2cbc29d'', N''international'', N''club'', N''Santos Laguna'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ebf2dba4-e0e4-5924-9433-3796568a270f'', N''international'', N''club'', N''Tampico Madero'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a837974f-357d-5424-9710-230f24b010fb'', N''international'', N''club'', N''Tepatitlán FC'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ade50e6a-7ed3-539e-abb1-708d14e4aba2'', N''international'', N''club'', N''Tiburones Rojos Veracruz'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''227d7109-3d46-584f-a1d7-d9b220d62e2d'', N''international'', N''club'', N''Tigres UANL'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3584e6e8-64d0-5d57-a5bf-cdcf4a21987a'', N''international'', N''club'', N''Tlaxcala FC'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''26cc4f3c-ce4e-596b-a320-74be50cf4ee9'', N''international'', N''club'', N''U. de C.'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dfd085f1-302f-5e4b-98a2-1871e4aab850'', N''international'', N''club'', N''Venados FC'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc4397dd-28c4-5e22-89b1-68f0fcf33d18'', N''international'', N''club'', N''Zacatepec'', N''Mexico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''95db8b54-df34-5961-aff9-c2a86cb27f78'', N''international'', N''club'', N''CS Petrocub Hîncești'', N''Moldova'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f66351b-bb1e-5f0e-8190-bde4a189f65b'', N''international'', N''club'', N''CS Tiligul-Tiras Tiraspol (1938-2009)'', N''Moldova'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''def073c4-d29f-576c-b7aa-6d994544cbd9'', N''international'', N''club'', N''FC Dacia Chișinău'', N''Moldova'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb94d929-83a7-5256-bb11-9f2ac49984d3'', N''international'', N''club'', N''FC Dinamo-Auto Tiraspol'', N''Moldova'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''92f38326-efcd-5410-b3a8-ddb8a8a1b082'', N''international'', N''club'', N''FC Sheriff Tiraspol'', N''Moldova'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a85e4aa-604f-55dd-9fa8-3ccebcc15246'', N''international'', N''club'', N''FC Veris (2011-2014)'', N''Moldova'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d46442ec-f39b-5b35-b5fa-b57e08bf4949'', N''international'', N''club'', N''FC Zimbru Chișinău'', N''Moldova'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''89a8bdd3-a779-5eba-a6a1-fe1a393178e1'', N''international'', N''national_team'', N''Moldova'', N''Moldova'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''faa76161-a06e-5687-b3bb-1b5c62ac50ff'', N''international'', N''club'', N''AS Monaco'', N''Monaco'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eb8ab83d-aef7-53a1-a71a-2ca9da6c847c'', N''international'', N''national_team'', N''Mongolia'', N''Mongolia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8dab5149-c683-5b97-94be-c42c4ed71e06'', N''international'', N''club'', N''FK Budućnost Podgorica'', N''Montenegro'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72998e8d-f0ed-5196-b1a0-ea01701799dc'', N''international'', N''club'', N''FK Jezero'', N''Montenegro'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe26ebcf-7fda-52c7-95ab-bfe32daa0f43'', N''international'', N''club'', N''FK Mogren (1920-2016)'', N''Montenegro'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''91299626-377d-5420-83b1-6f478eac4367'', N''international'', N''club'', N''FK Mornar'', N''Montenegro'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f32f0114-053f-5ff2-98c1-422d971ba1b0'', N''international'', N''club'', N''FK Podgorica'', N''Montenegro'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6d83a0e2-33b8-553f-bcd2-8380e4e85965'', N''international'', N''national_team'', N''Montenegro'', N''Montenegro'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f689f8b4-d51a-5fcd-9225-7911fd96c622'', N''international'', N''national_team'', N''Montserrat'', N''Montserrat'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f18a01ad-364c-5d82-a3cb-4713378f292c'', N''international'', N''national_team'', N''Morocco'', N''Morocco'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c589774c-3729-5691-87c0-a6bf2dd66ba3'', N''international'', N''club'', N''Raja Casablanca'', N''Morocco'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''552e0bf3-1eb0-5034-b3ab-d36fec7ad359'', N''international'', N''club'', N''Wydad Casablanca'', N''Morocco'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''adfa3420-ac01-5f26-9d55-dde4fadb5041'', N''international'', N''national_team'', N''Mozambique'', N''Mozambique'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''84a4c4b3-35aa-5e46-80a6-57cd538eb48a'', N''international'', N''national_team'', N''Myanmar'', N''Myanmar'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''15dc8ba4-cb0b-5e38-bb0a-c7376e05f75f'', N''international'', N''national_team'', N''Namibia'', N''Namibia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d745a029-5097-5a47-9ecb-6a03734ca4c8'', N''international'', N''national_team'', N''Nepal'', N''Nepal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dc52e2dc-2285-5d60-83e2-c12f5c9175a1'', N''international'', N''club'', N''ADO Den Haag'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16e10a7e-aca1-5579-be93-c4b7cda1736b'', N''international'', N''club'', N''Ajax Amsterdam'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''406bb769-2f10-5dc1-8944-5d4d6e1d951c'', N''international'', N''club'', N''Almere City FC'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ffb9192e-6970-5a4f-a754-3007d387adad'', N''international'', N''club'', N''Amsterdamsche FC'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31ab1c1f-70c7-568e-a13c-d7194bfefb09'', N''international'', N''club'', N''AZ Alkmaar'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c0e3498-1482-5d88-a5ec-f7fbddde6bc9'', N''international'', N''club'', N''BV De Graafschap'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a1e96d9f-54ad-579d-87bc-f6eb8bfde7a3'', N''international'', N''club'', N''DOS Utrecht'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c3ef425e-0d79-5397-b218-5744f230fe5d'', N''international'', N''club'', N''DWS Amsterdam'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0c04b9b1-766a-5562-9c4b-ff14cb441ce4'', N''international'', N''club'', N''Excelsior Maassluis'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''8cce85b1-0f3a-596d-a142-c32e18c9669d'', N''international'', N''club'', N''FC Amsterdam (1972-1982)'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b6744373-ae61-513a-a37b-0e601bf66cd9'', N''international'', N''club'', N''FC Den Bosch'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d5a49f10-b155-533c-9926-fc54e9907693'', N''international'', N''club'', N''FC Dordrecht'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ebc88ad9-dafd-5100-b3d2-5df91fa742e0'', N''international'', N''club'', N''FC Eindhoven'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9576b6ad-b961-53df-9091-86a382e8da60'', N''international'', N''club'', N''FC Emmen'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d6e821a0-2cac-53ab-9205-305bf85fbd17'', N''international'', N''club'', N''FC Groningen'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c336fb0a-ab03-522f-9059-e2fd07ae58a9'', N''international'', N''club'', N''FC Oss'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c1bdcfc-433c-5462-b284-f4317d909764'', N''international'', N''club'', N''FC Twente'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''22143a13-18a4-5bef-b3a6-d8395d03b6a2'', N''international'', N''club'', N''FC Utrecht'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4839e345-8e3c-5f44-8df4-bab7e126eb57'', N''international'', N''club'', N''FC Volendam'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a894debb-ced7-57a3-8cab-8d60bdafa90c'', N''international'', N''club'', N''Feyenoord Rotterdam'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''964fe8da-de78-57ef-a00c-dabe470a208f'', N''international'', N''club'', N''Fortuna Sittard'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cbeaa641-7495-5092-94f4-dd1b91353f95'', N''international'', N''club'', N''Go Ahead Eagles'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''afd5978d-6d8f-5b6e-8207-1c42a1232811'', N''international'', N''club'', N''Helmond Sport'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fb56721c-68d6-5fa9-bf75-497c1eb2bb41'', N''international'', N''club'', N''Heracles Almelo'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3d8e783a-4bf1-5f7d-9a0b-5d783272ee9d'', N''international'', N''club'', N''HFC Haarlem (1889-2010)'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''603c7f86-b9c6-572b-82cd-dfe15e7400f1'', N''international'', N''club'', N''MVV Maastricht'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d104ab38-d2fd-5b91-92ce-e3cc54fe4d66'', N''international'', N''club'', N''NAC Breda'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''90100b5e-1d60-5447-b012-454071207229'', N''international'', N''club'', N''NEC Nijmegen'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c8a34124-bd9f-51a5-895d-f1ad346f2560'', N''international'', N''national_team'', N''Netherlands'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a19ff31a-5a0b-5566-822f-ca9b1c85f18f'', N''international'', N''club'', N''PEC Zwolle'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a1e16e1-9959-5d06-8629-633b7fb7bd15'', N''international'', N''club'', N''PSV Eindhoven'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8de677d0-6384-5533-8784-b2764aef43fc'', N''international'', N''club'', N''Quick Boys'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16a3ccf1-a476-5062-8494-db0817aa80f8'', N''international'', N''club'', N''Rapid JC Heerlen (1954-1962)'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe9e522f-6a2d-50a3-ad59-27f9f8ad107a'', N''international'', N''club'', N''RBC Roosendaal'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''196ccb3c-9f3c-5e7f-9994-449a45fbed49'', N''international'', N''club'', N''RKC Waalwijk'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''876d2fe2-2c6d-525a-bb4e-e25dbf2e9764'', N''international'', N''club'', N''Roda JC Kerkrade'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1b0d63f5-055d-5ccf-8906-38526bec6796'', N''international'', N''club'', N''SBV Excelsior Rotterdam'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d4b2d1b1-b4a4-55e6-a70c-dd993553b3cc'', N''international'', N''club'', N''SC Cambuur'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b578195e-8ccd-50b5-8365-4cac13e53369'', N''international'', N''club'', N''SC Heerenveen'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8ecc967b-951c-507d-8f01-88cb60675605'', N''international'', N''club'', N''SC Telstar'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96f8066e-4a6b-5e19-91b1-39917a5a9738'', N''international'', N''club'', N''Sparta Rotterdam'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a922efcb-7890-55e4-92f9-780615e24615'', N''international'', N''club'', N''SV SVV'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b837a584-5b43-576b-aa20-8bacc6254639'', N''international'', N''club'', N''USV Hercules'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c655cabf-7c2e-517c-9521-2874617a53d3'', N''international'', N''club'', N''Vitesse Arnhem'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''afe6ee87-c146-5ee9-b542-b4a64c7cc4ec'', N''international'', N''club'', N''VVV Venlo'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a2535185-9099-5ada-9d93-7094187ec7bc'', N''international'', N''club'', N''Willem II Tilburg'', N''Netherlands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9e15b0b0-9dfe-5c70-8548-d1f44a799774'', N''international'', N''national_team'', N''New Caledonia'', N''New Caledonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f37a550a-7f7c-55a6-b278-f1b342228ae2'', N''international'', N''club'', N''Auckland City FC'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0dd13dbd-5386-59d7-9282-a15ceaeb62e1'', N''international'', N''club'', N''Canterbury United'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c09d3a01-118a-5491-b7a8-68ff20a820a3'', N''international'', N''club'', N''Eastern Suburbs'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3af35078-be33-5665-9373-1212758030ec'', N''international'', N''club'', N''Hamilton Wanderers'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''c2d737f9-e354-5a9b-8db8-e3e0a23db9c7'', N''international'', N''club'', N''Hawke''''s Bay United'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8d4575a7-f060-5fee-8eca-37e36c774707'', N''international'', N''national_team'', N''New Zealand'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''63ebe17d-7cd2-5e26-b85b-ca3c24263557'', N''international'', N''club'', N''Southern United'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96f6531f-6b25-527b-a658-0f1edab5a59f'', N''international'', N''club'', N''Tasman United'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''381a3ff8-1a7d-542c-a33b-9901eb82a797'', N''international'', N''club'', N''Team Wellington'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3fb4ed84-5eb4-596d-a3f2-7167938a590f'', N''international'', N''club'', N''WaiBOP United (-2016)'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa1de20a-8dc0-5788-b534-5923df602c16'', N''international'', N''club'', N''Waitakere United'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''51b1a70d-b041-5c76-857e-efc41773c191'', N''international'', N''club'', N''Wellington Phoenix'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d07fa926-5a97-5859-bb25-7fe4296c0612'', N''international'', N''club'', N''YoungHeart Manawatu'', N''New Zealand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3aefca5f-fbc8-53ca-b945-aee2929521f0'', N''international'', N''national_team'', N''Nicaragua'', N''Nicaragua'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dbffd1a8-6c36-5611-8bee-041cc9f58982'', N''international'', N''club'', N''Real Estelí'', N''Nicaragua'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0e0c6d1-eba1-52ac-9b7e-d61daac470d8'', N''international'', N''national_team'', N''Niger'', N''Niger'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5574f90e-b919-5241-b2d8-a77513c4a6ae'', N''international'', N''national_team'', N''Nigeria'', N''Nigeria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fa51a415-a888-5666-9cf4-912515a07d71'', N''international'', N''national_team'', N''North Korea'', N''North Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c1eea548-8d26-5f97-ae75-364a23ef0cc7'', N''international'', N''national_team'', N''North Macedonia'', N''North Macedonia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''39b06ca0-1e29-574f-8b0b-eba6c124c87f'', N''international'', N''club'', N''Annagh United FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66c91610-02f2-5696-a895-c279ca188a2c'', N''international'', N''club'', N''Ards FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''53bbc387-8d3a-5b68-b600-6c45e8fe36ff'', N''international'', N''club'', N''Ballinamallard United FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ab454de0-f1b0-5e7a-b1dc-b82301217395'', N''international'', N''club'', N''Ballymena United FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cc810875-4a6e-5690-acf5-44e3e07664ba'', N''international'', N''club'', N''Bangor FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6f3222d0-a116-5070-aa66-7de6ae41f861'', N''international'', N''club'', N''Crusaders FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d129b5f5-7b09-57b8-98f3-9b6720e90577'', N''international'', N''club'', N''Derry City FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''754fcc40-2442-50ca-853c-5b29e66c41bb'', N''international'', N''club'', N''Dundela FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6e2e2a43-c39c-5310-8d5c-cc97cdda9bf6'', N''international'', N''club'', N''Dungannon Swifts FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b9705a75-d31e-51f6-98ba-90560838ff06'', N''international'', N''club'', N''Glentoran FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3bd63732-ea8b-5a2a-8909-0732ee3e538e'', N''international'', N''club'', N''Institute FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2bd176d0-783b-5c5e-9a1a-644728f277cb'', N''international'', N''club'', N''Knockbreda FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''04773162-c443-5eab-9521-c9aaeee73232'', N''international'', N''club'', N''Linfield FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''57028cb2-043a-5305-8e91-ca46b137761b'', N''international'', N''club'', N''Lisburn Distillery FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b6df683-ec12-5b41-82df-88585e7d4067'', N''international'', N''club'', N''Loughgall FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''354175f3-3fbf-5296-a250-2148d4a7e3fb'', N''international'', N''club'', N''Newington FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0b2c3566-ba18-5144-9cb4-a83de040f7b0'', N''international'', N''club'', N''Newry City AFC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21f13fb2-6500-5bb0-89d4-a66c722f38dc'', N''international'', N''national_team'', N''Northern Ireland'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c69cc37-651d-5c4a-bda2-a3bc8a8cd942'', N''international'', N''club'', N''Portadown FC'', N''Northern Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''243f7fc2-2de9-5656-8167-a4979c4335a0'', N''international'', N''club'', N''Aalesunds FK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b1f8bca-9dca-5271-94f5-6a551b1c17ae'', N''international'', N''club'', N''Bodø/Glimt'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2084b0e5-2797-5184-8b4c-11e896c12dad'', N''international'', N''club'', N''Bryne FK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fa2292d0-bbe3-5331-bab3-e75f4623dcab'', N''international'', N''club'', N''Egersunds IK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit))');
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] OFF;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] ON;
    EXEC(N'INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''8911a35a-aa55-5c16-8c6c-61aa5210e24a'', N''international'', N''club'', N''FK Haugesund'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f3e492a-c354-5a4d-b2a0-83ebcd93ba0b'', N''international'', N''club'', N''FK Jerv'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b26a17b0-dc54-5216-ad70-0446f9c85d36'', N''international'', N''club'', N''Fredrikstad FK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc05d7d3-c474-5b7c-8ee4-d9481c5cfa1f'', N''international'', N''club'', N''Frigg Oslo FK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f38c88d9-250e-584b-9ecb-bd6fc6db7aa0'', N''international'', N''club'', N''Hamarkameratene'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0114cf60-1e80-5204-8631-cc6285e064f9'', N''international'', N''club'', N''Hønefoss BK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fd9f5a06-56e3-512d-a87a-aaae6932c3a9'', N''international'', N''club'', N''IK Start'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d35f6985-c45b-58c9-9645-15542f3fc643'', N''international'', N''club'', N''IL Hødd'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8c95f522-e627-53e4-9190-7b116facc5ed'', N''international'', N''club'', N''KFUM-Kameratene Oslo'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b4bcc3f4-1cde-58af-ab78-3f230f5fed61'', N''international'', N''club'', N''Kongsvinger IL'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''194cf3df-1db5-5c4c-9212-d26469aa3920'', N''international'', N''club'', N''Kristiansund BK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a6b3586e-1c7c-5bf5-a55c-1ed1333592bc'', N''international'', N''club'', N''Lillestrøm SK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d896577c-4e50-544a-a354-cf2fb781ad43'', N''international'', N''club'', N''Lyn Oslo'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3d685631-d0bf-5159-84c1-9b337a98871a'', N''international'', N''club'', N''Mjøndalen IF'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f88edfc0-1b36-5fb0-a24c-1204e0fc1632'', N''international'', N''club'', N''Molde FK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8f790cb2-e63d-5cc4-92e2-4e176d55b4dd'', N''international'', N''club'', N''Moss FK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3a81a2c9-d4f5-5283-801a-e632e9c3b9b3'', N''international'', N''club'', N''Nest-Sotra Fotball'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93d6e54d-8e8b-551e-8318-16d86a121f34'', N''international'', N''national_team'', N''Norway'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ee2e608f-d736-59cd-b636-11f4655b7792'', N''international'', N''club'', N''Notodden FK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''acb9afa7-8995-557c-85bc-361510d3ffd6'', N''international'', N''club'', N''Odds BK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''653cbd1c-b119-588e-8074-2c4382670e97'', N''international'', N''club'', N''Ranheim'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d245f5bc-14ee-556c-a69d-717921af6fb5'', N''international'', N''club'', N''Raufoss IL'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a859c03e-c532-5ff6-8d90-e12ef4fc41cc'', N''international'', N''club'', N''Rosenborg BK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''362c5b4b-f1ec-5221-9dff-1676a40c1173'', N''international'', N''club'', N''Sandefjord'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4af6db08-0957-5a1b-a148-c95acd528185'', N''international'', N''club'', N''Sandnes Ulf'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2c85de56-7d99-5f06-a6f5-1d54bbc4e5ac'', N''international'', N''club'', N''Sarpsborg 08'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72649ddd-f376-5a61-b4a7-3b4440b94502'', N''international'', N''club'', N''SK Brann'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a043bf5a-e2e9-58ad-ad50-be9c7c10f28f'', N''international'', N''club'', N''SK Haugar'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0c64a6de-6f00-575f-b3c3-7c10e1706fe2'', N''international'', N''club'', N''Skeid Fotball'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eeb254d3-e7c0-55ec-8118-e3863c74a053'', N''international'', N''club'', N''Sogndal'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eba31be5-2a3d-5328-b645-650e3ea54590'', N''international'', N''club'', N''Stabæk'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f9b8433d-44b4-5ae6-b5d0-1d2131938817'', N''international'', N''club'', N''Strømmen IF'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''91c522a5-a01d-5fb2-9189-eb5cbc64db7b'', N''international'', N''club'', N''Strømsgodset IF'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''81ad6bfb-db4c-5cad-893c-d2118cc73234'', N''international'', N''club'', N''Tromsdalen UIL'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5b0ac14c-3735-598c-8865-2f6b8292c887'', N''international'', N''club'', N''Tromsø IL'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''168e1014-abaf-517f-bda4-c47b2e6d2fe5'', N''international'', N''club'', N''Ullensaker/Kisa IL'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fd1897c3-29ed-5a12-b658-924556e040a3'', N''international'', N''club'', N''Viking FK'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3cbdc81a-7052-5a43-bb26-d23089eee32e'', N''international'', N''club'', N''Vålerenga Fotball'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b886865-6b3f-5962-87b5-557a4a5cd120'', N''international'', N''club'', N''Åsane Fotball'', N''Norway'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0074b39-701d-5055-aef6-022ed2fc8c7f'', N''international'', N''national_team'', N''Oman'', N''Oman'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''07c0686e-667b-5597-a334-9eb3539a79b4'', N''international'', N''national_team'', N''Pakistan'', N''Pakistan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''64f3a3d6-9f2b-5947-be3c-258738530633'', N''international'', N''national_team'', N''Palestine'', N''Palestine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''ce23f5f6-c81c-5ec4-902e-fa52a3c19803'', N''international'', N''club'', N''CA Independiente de La Chorrera'', N''Panama'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ec282816-9f2a-58e3-a7d6-f1781887289f'', N''international'', N''club'', N''Chorrillo FC'', N''Panama'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1803fda8-730a-50ac-81ea-0532a790e61d'', N''international'', N''club'', N''Club Deportivo Árabe Unido'', N''Panama'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5792641d-37a0-5d64-bec8-d9eec6e392db'', N''international'', N''national_team'', N''Panama'', N''Panama'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1958b31a-a4f7-58e8-b34e-5c8a8b13c6c7'', N''international'', N''club'', N''San Francisco FC'', N''Panama'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2b2565e5-75db-5406-9d7c-40e3dc0b88d0'', N''international'', N''club'', N''Tauro FC'', N''Panama'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e6694cc1-701c-5649-9157-673bab642660'', N''international'', N''national_team'', N''Papua New Guinea'', N''Papua New Guinea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8697b39f-c61d-5b0b-a953-76c38326d70c'', N''international'', N''club'', N''2 de Mayo'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b03a733-0e0c-5691-bda5-c02eb2c73aba'', N''international'', N''club'', N''3 de Febrero'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e5c1dd54-815b-59ff-b26b-2f66299f03e5'', N''international'', N''club'', N''Cerro Porteño'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e04726de-9831-5f9f-84eb-ba8bfeb11bd3'', N''international'', N''club'', N''Club General Díaz'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ae2271b-7785-59b7-bdbf-d480511b75c2'', N''international'', N''club'', N''Club Guaraní'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12713aeb-b565-5e7d-9b73-39e3b34e4d0a'', N''international'', N''club'', N''Club Nacional'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''36a9b208-ff23-56e6-82f2-cd9733579564'', N''international'', N''club'', N''Club Olimpia'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a4732f8-d704-5283-8819-026106b4a2d1'', N''international'', N''club'', N''Club River Plate'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7844b1e-d235-5fb2-8895-86be5bae708a'', N''international'', N''club'', N''Club Sol de América'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''59269b9e-ea00-54d6-928a-4299f4f6d31e'', N''international'', N''club'', N''Club Sportivo San Lorenzo'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b10bd50d-fb29-5f6d-931e-6bf453a1c4b0'', N''international'', N''club'', N''Deportivo Capiatá'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d517d55f-88b1-565d-a693-fe9d02d7293a'', N''international'', N''club'', N''Deportivo Santaní'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5811a9a2-4de0-5db8-89b7-d0286d1b16f6'', N''international'', N''club'', N''General Caballero (JLM)'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e2ac4ac0-1977-5b94-be6a-11f6b2870539'', N''international'', N''club'', N''Guaireña FC'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''46ac01eb-9ba2-5751-876e-6d9feb58f0c7'', N''international'', N''club'', N''Libertad Ascunción'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7fc5cc17-eb87-5b1a-b5ae-f766ce12b600'', N''international'', N''national_team'', N''Paraguay'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b0aacdf2-58ab-5e78-b62d-b0e0afdac8f5'', N''international'', N''club'', N''Resistencia FC'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3d8f2a79-cf30-505f-a170-dc238cbb99e9'', N''international'', N''club'', N''Sportivo Ameliano'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''89e4d04f-3707-575c-855e-79779de8d48d'', N''international'', N''club'', N''Sportivo Luqueño'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2ccf4aa1-1cad-5cb7-8e27-9f17d4ed0e1d'', N''international'', N''club'', N''Tacuary'', N''Paraguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6a796a95-8734-5d6d-8dc6-eacb199fd022'', N''international'', N''club'', N''Academia Cantolao'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''30df06b4-deb2-52e0-8b33-f631b8927d03'', N''international'', N''club'', N''AD Comerciantes FC'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fbb4fa77-1a78-55d6-84a6-4d521295a0b9'', N''international'', N''club'', N''ADT Tarma'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''32e990c9-7530-5c17-9a89-97d39acacf17'', N''international'', N''club'', N''Alianza Atlético'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8384cbbe-52f1-55ec-90d3-9882e8b5453c'', N''international'', N''club'', N''Alianza Lima'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c798b5c9-8b72-5ef6-b0ef-86c13edfef5e'', N''international'', N''club'', N''Alianza Universidad'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''655539f5-7bca-52af-a7a9-9c452e8ad1b0'', N''international'', N''club'', N''Ayacucho FC'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5aff6095-5b00-58e8-95e2-9cef477cc757'', N''international'', N''club'', N''Carlos A. Mannucci'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3d7e8b1-660b-5e13-8e49-e4e0e38e4e06'', N''international'', N''club'', N''Club Atlético Grau'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7cf1631f-892c-54ac-991f-747a17ca47cb'', N''international'', N''club'', N''Club Cienciano'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7b6f10c-20ef-52ca-8d4e-fe6a3697c4c8'', N''international'', N''club'', N''Club Deportivo Universidad de San Martín de Porres'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''abebae89-e952-5824-9818-59bc38524864'', N''international'', N''club'', N''Club Sport Rosario'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8ce60ca-2a3f-539c-9954-c05b738a7027'', N''international'', N''club'', N''Club Universitario de Deportes'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''33a5980e-149e-5897-94fb-7216e32ff4db'', N''international'', N''club'', N''Comerciantes Unidos'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7bba24c5-71a5-5b0b-89bb-50060198f899'', N''international'', N''club'', N''Cusco FC'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''0d27c900-0396-5c3d-871e-a930e2c858f4'', N''international'', N''club'', N''Deportivo Binacional FC'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7cc47c3-92fa-543f-a041-eaf6deb93cf3'', N''international'', N''club'', N''Deportivo Coopsol'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a4f5a050-dd26-555b-a8d3-9a74b16f7606'', N''international'', N''club'', N''Deportivo Garcilaso'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5575cf95-61ae-5563-b957-0f22eb1b1d5e'', N''international'', N''club'', N''Deportivo Municipal'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''358066b3-5d09-5bbc-b341-816c069c220f'', N''international'', N''club'', N''FBC Melgar'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''26ea251b-15d0-52e3-af00-a0e4e8e1f7d5'', N''international'', N''club'', N''FC Carlos Stein'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''acbc4912-0b02-5210-ba9a-3d59d7dd0189'', N''international'', N''club'', N''Juan Aurich'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c9ccc9d6-5857-5775-8eaf-4ede35628e08'', N''international'', N''club'', N''Los Chankas'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6460b676-4036-59e1-8e67-413734831674'', N''international'', N''club'', N''Molinos El Pirata'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''daae5919-1eb4-5571-a61a-bc7e1a04edfe'', N''international'', N''national_team'', N''Peru'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''84a05698-224c-5d88-a129-a887787e0586'', N''international'', N''club'', N''Santos de Nasca FC'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''90bfa14e-9c6e-56d5-853f-2b984f134d89'', N''international'', N''club'', N''Sport Boys'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''57c530f9-b185-5335-b8cb-ead0bf35042d'', N''international'', N''club'', N''Sport Huancayo'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7ba0ff74-3b2a-514d-89e2-567dd4d51279'', N''international'', N''club'', N''Sporting Cristal'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fd6ccb8f-b2cf-5fcf-be5f-b033f7ee6802'', N''international'', N''club'', N''Universidad César Vallejo'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d407e00a-3c57-5cd7-81eb-9c5a6131771d'', N''international'', N''club'', N''Universidad Técnica de Cajamarca'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ab141036-b983-5c4f-8b02-3ffa5e2b5af6'', N''international'', N''club'', N''Unión Comercio'', N''Peru'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d99caba-e363-55eb-ad9d-2fc6c1f31daf'', N''international'', N''national_team'', N''Philippines'', N''Philippines'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d34c3ed-04e5-52a4-ab26-5d3b21c785da'', N''international'', N''club'', N''Amica Wrońki (1992-2007)'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0a57d4fd-b127-565a-a12f-7cdf39f18c61'', N''international'', N''club'', N''Arka Gdynia'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0e4a217e-91d1-5790-b23a-cc0bc403a261'', N''international'', N''club'', N''Bruk-Bet Termalica Nieciecza'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2489abd3-3883-55f8-8269-bfb5bd73798b'', N''international'', N''club'', N''Chrobry Głogów'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93607012-4e9b-57e9-a342-509d2c6b07d9'', N''international'', N''club'', N''Dyskobolia Grodzisk Wielkopolski'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f197a5d6-46d5-59fd-998c-124830fa218d'', N''international'', N''club'', N''GKS Bełchatów'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fb187741-f1d1-55a3-8592-b42ff89dc3a5'', N''international'', N''club'', N''GKS Katowice'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9f026808-7e74-5752-a725-4bd57706098f'', N''international'', N''club'', N''GKS Tychy'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''791f9798-44b0-5250-b597-e8ca8d37e0ae'', N''international'', N''club'', N''Gwardia Warszawa'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f6ebe77-3062-51ea-a6cf-af978557e970'', N''international'', N''club'', N''Górnik Zabrze'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9ca6602-f405-51f4-a373-7e67f1ddc565'', N''international'', N''club'', N''Górnik Łęczna'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2ed2df4d-a634-50fb-a05a-c9c52b553a02'', N''international'', N''club'', N''Hutnik Kraków'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''773aedb0-5cc5-5499-8462-7ea8f5a92d21'', N''international'', N''club'', N''Jagiellonia Białystok'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0d3d429-2522-5bb4-ac02-6ca9bcd5136f'', N''international'', N''club'', N''KKS Lech Poznań'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''231beb00-d267-57dd-a8ff-2dc3f4021fdc'', N''international'', N''club'', N''Korona Kielce'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a9c54c8-03d3-56ff-9476-3b95a52f7702'', N''international'', N''club'', N''KS Cracovia'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''45312ffe-5bd9-580f-8e88-8595a03ebbcd'', N''international'', N''club'', N''KS Wisła Puławy'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cbc01378-b821-5557-b203-bf6779678c99'', N''international'', N''club'', N''KSP Polonia Warszawa'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''118cf44b-ab2e-5b3a-a815-299d91919966'', N''international'', N''club'', N''Lechia Gdańsk'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''52ecc9f6-0a5d-588a-8684-fbcf353a2ec6'', N''international'', N''club'', N''Legia Warszawa'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ccf1db0e-ac74-539a-8503-f9b4ffd761ed'', N''international'', N''club'', N''Miedź Legnica'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f67558d3-0782-534d-bf66-a28019f9bcac'', N''international'', N''club'', N''Motor Lublin'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf484eee-c212-5f9e-8014-cdf374a7deb1'', N''international'', N''club'', N''Odra Opole'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1cc1d1cc-0c73-5e10-87fb-73b84b5e354c'', N''international'', N''club'', N''Odra Wodzisław'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''d8290cc9-b8ff-5b81-8c94-625fd5f26ba2'', N''international'', N''club'', N''OKS Stomil Olsztyn'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''55247fab-8f0e-5914-9490-789759ea0361'', N''international'', N''club'', N''Piast Gliwice'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''affb47fb-54b9-52d1-909c-105b8ac46b96'', N''international'', N''club'', N''Podbeskidzie Bielsko-Biała'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''567d19b8-6be6-547a-8282-5c96e69ac817'', N''international'', N''club'', N''Pogoń Szczecin'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c17e6afe-d22a-5c59-a2c0-d8d21b003d68'', N''international'', N''national_team'', N''Poland'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3c0d044c-1b11-56e7-a327-42b16bceece5'', N''international'', N''club'', N''Polonia Bytom'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''479736ad-a5e8-5122-b1bb-d374f62ff1eb'', N''international'', N''club'', N''Puszcza Niepołomice'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8ec40e0-29f9-5b5d-b6ee-4bec024cd877'', N''international'', N''club'', N''Radomiak Radom'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf713395-54e2-569f-a3ce-e309dae82404'', N''international'', N''club'', N''Raków Częstochowa'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8fb8ed4f-a5e6-5311-b674-0ffc0c0a7cca'', N''international'', N''club'', N''Resovia Rzeszów'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2876e5ce-1843-5e54-9653-dd7ad9e39941'', N''international'', N''club'', N''Ruch Chorzów'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9bf6e33f-2132-51fb-b859-58d18f0572ff'', N''international'', N''club'', N''Sandecja Nowy Sącz'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''187275fb-cbc6-572f-af63-827b2c276ef7'', N''international'', N''club'', N''Stal Mielec'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1043dfc5-0f4a-5ee4-83c9-51e621b9f66f'', N''international'', N''club'', N''Stal Rzeszów'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca2289a6-36b7-59de-bffd-18c011d4436c'', N''international'', N''club'', N''Szombierki Bytom'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ea2612c-15d2-5b8a-ba86-43ce801bdb09'', N''international'', N''club'', N''Warta Poznań'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''22fd58de-8de1-595c-b837-6f31c062e7c0'', N''international'', N''club'', N''Widzew Łódź'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0c55dd2e-4334-5ea3-bb97-d418b8dbe318'', N''international'', N''club'', N''Wisła Kraków'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''750a120c-e69d-5cef-8e47-5caec7c56e89'', N''international'', N''club'', N''Wisła Płock'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5ca937b3-1518-5108-a7f7-ba4b06729fad'', N''international'', N''club'', N''WKS Śląsk Wrocław'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''189a224e-d406-5701-adae-998a64c24ca9'', N''international'', N''club'', N''Zagłębie Lubin'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a3ea58ea-5eb5-51d0-8963-a67d3e683934'', N''international'', N''club'', N''Zagłębie Sosnowiec'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9139e107-99f1-5b86-844f-0975c987eec2'', N''international'', N''club'', N''Zagłębie Wałbrzych'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3c7bbc6d-01bc-5597-91a5-c6d20e1eb2fb'', N''international'', N''club'', N''Zawisza Bydgoszcz'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''baea4853-5502-5d6e-adc4-4e3c54cd1313'', N''international'', N''club'', N''ŁKS Łódź'', N''Poland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e7bdb22d-ee3e-5b18-934f-a30609930366'', N''international'', N''club'', N''AC Marinhense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d76bdc1e-4d36-58a1-ad17-256c595d7c38'', N''international'', N''club'', N''Académica de Coimbra'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5c952916-4296-5a41-bad7-ab2595ccf3fb'', N''international'', N''club'', N''Académico Viseu'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb140638-e4f9-51f1-9f6d-8505ccd567fd'', N''international'', N''club'', N''Amarante FC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''abdf21a8-4982-5a46-aafc-bd5b130ee669'', N''international'', N''club'', N''Anadia FC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9489c63b-a4a9-5d7c-a187-32f062eda51f'', N''international'', N''club'', N''AVS Futebol'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eeced63e-117d-5475-b0af-5dec55427d87'', N''international'', N''club'', N''Boavista FC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b03a21e6-85eb-55e2-91a5-fa10d7f28ed6'', N''international'', N''club'', N''Casa Pia'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f9d4fe46-d7ad-54d8-bf26-5c052c35909e'', N''international'', N''club'', N''CD Aves'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''023710fd-9abe-5ddf-b653-78b3de969de9'', N''international'', N''club'', N''CD Cova Piedade'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4af9dd92-9886-5dc3-b2e3-72c9746b525a'', N''international'', N''club'', N''CD Feirense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1bc706fe-d5be-59f2-8625-a9d156354c9b'', N''international'', N''club'', N''CD Mafra'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f1fa8d1a-2785-57d4-9498-e92c0b6397b9'', N''international'', N''club'', N''CD Nacional Madeira'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3d5fe9e9-e539-5a4b-9d05-6965dfc18098'', N''international'', N''club'', N''CD Santa Clara'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1be01a3f-f873-5840-a8da-6c439e95b8fe'', N''international'', N''club'', N''CD Tondela'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''716c001e-9c78-53f6-8dbd-983457f17e4d'', N''international'', N''club'', N''CD Trofense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c9b45781-db9e-5b58-9c2d-d7edcb8c189d'', N''international'', N''club'', N''CF Estrela da Amadora'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''a554e091-1333-50c6-832c-cff833308cdc'', N''international'', N''club'', N''CS Marítimo'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''98f88391-a0f0-5edf-b83a-4b05197c0d0f'', N''international'', N''club'', N''CU Fabril Barreiro'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''29708fd5-164a-50b3-87e0-3b447642cab8'', N''international'', N''club'', N''Desportivo de Chaves'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1f1b75d5-bd48-5069-8be4-8087ddc71b13'', N''international'', N''club'', N''Estoril Praia'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f4212f37-ee65-5cd9-9ff2-27e722bc5c48'', N''international'', N''club'', N''FC Alverca'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''43374fc2-e04d-51fa-9b0c-b4d37c4b146e'', N''international'', N''club'', N''FC Arouca'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cd7b7874-9978-53fd-ada1-a7908ca39f77'', N''international'', N''club'', N''FC Barreirense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2f9d1b5c-59e9-51ed-9db5-1c3a23920d7c'', N''international'', N''club'', N''FC Famalicão'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''46eb59c7-b88b-550d-9770-8f6353164aa5'', N''international'', N''club'', N''FC Felgueiras'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''63ad8eb3-047a-506f-b8a0-8e564daebae0'', N''international'', N''club'', N''FC Paços de Ferreira'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bbf55610-20d9-54f3-9f4f-f14587e5431b'', N''international'', N''club'', N''FC Penafiel'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''907948df-dd26-50af-bd2b-791f1f248d52'', N''international'', N''club'', N''FC Porto'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f7a262d7-54cd-50d0-9c3d-30d098990d02'', N''international'', N''club'', N''FC Tirsense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2bb70b43-58e0-5b65-bd59-9840cefed80d'', N''international'', N''club'', N''FC Vilaverdense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''56b0d9aa-2717-5a0d-8456-0ee100090cce'', N''international'', N''club'', N''FC Vizela'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0082e56c-58bc-59c7-9c3b-82ae1886d5b5'', N''international'', N''club'', N''GD Chaves'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9150565a-af6a-5595-9b65-4d6a05a3cb41'', N''international'', N''club'', N''Gil Vicente FC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2ed06989-fbb2-5e4d-b6d0-3ce3916034d2'', N''international'', N''club'', N''Leixões SC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b75c340d-9bb0-5c6c-8f46-039136986c64'', N''international'', N''club'', N''Leça FC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''674af4cb-7d25-5df5-bc70-ba0b424f402e'', N''international'', N''club'', N''Moreirense FC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e45f12a0-64ad-5b0a-a7a8-2e2eacc2e513'', N''international'', N''club'', N''Naval 1º de Maio'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c24d46f2-4fa9-5fd8-a54f-a67b1d5919a1'', N''international'', N''club'', N''Os Belenenses'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bce242fa-9d65-59b7-bf55-5c045edb1093'', N''international'', N''club'', N''Portimonense SC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dd7230f7-33e2-5a56-acea-587136c9a403'', N''international'', N''national_team'', N''Portugal'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bde84946-e0f5-5302-a5ae-871c601b18d2'', N''international'', N''club'', N''Rio Ave FC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1a7de552-e542-5fd5-85c3-0ee10bb69976'', N''international'', N''club'', N''SC Beira-Mar'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b7ffca2-b545-5015-9e2b-7dbf5050a8f5'', N''international'', N''club'', N''SC Braga'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''199fd713-3ad8-56d1-bb46-530ba95e47cb'', N''international'', N''club'', N''SC Campomaiorense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''00a7cf4c-e2e6-5054-8092-6fb871892ce8'', N''international'', N''club'', N''SC Covilhã'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ce49e461-6b20-537b-aa41-05ce7c265dd5'', N''international'', N''club'', N''SC Farense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''da497e3f-8ef6-5a98-a84d-0cddfc02df1c'', N''international'', N''club'', N''SC Olhanense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e31ba40c-67ef-5f27-bb1c-73a332e2b6ed'', N''international'', N''club'', N''SC Salgueiros'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''236d10fb-a5e4-544b-83cb-41155f688ced'', N''international'', N''club'', N''SC União Torreense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6be5d3e5-886a-5f34-97c3-2ad97bf70076'', N''international'', N''club'', N''SL Benfica'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ba581593-9c59-5f4e-8b10-6735c5767be8'', N''international'', N''club'', N''Sporting CP'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc8ad455-e955-5148-9921-704df70e4d77'', N''international'', N''club'', N''Sporting de Espinho'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''152bca8e-3f86-5ec9-9d36-80f6cecafbe0'', N''international'', N''club'', N''UD Oliveirense'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7fc4d451-ec6c-5007-88ca-2c3e28ae69b0'', N''international'', N''club'', N''UD Vilafranquense (-2023)'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f649badc-5ef3-5fdd-b1a3-c1ecf4f78940'', N''international'', N''club'', N''União da Madeira'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24ed76f0-7154-588e-bbe4-d77260209d40'', N''international'', N''club'', N''União de Leiria'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8227c3d-0410-5950-8a95-0162278558a6'', N''international'', N''club'', N''Varzim SC'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''337b90ea-e1e6-5462-8d87-22ac4d56a6c2'', N''international'', N''club'', N''Vitória de Guimarães'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''65db8784-32f4-5bfa-9391-21a70469c980'', N''international'', N''club'', N''Vitória de Setúbal'', N''Portugal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c0989507-cc25-5922-9d2f-4a39ddbe08b8'', N''international'', N''national_team'', N''Puerto Rico'', N''Puerto Rico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8f93682-c0c5-5399-b032-ccc39f4ea39e'', N''international'', N''club'', N''Puerto Rico Islanders'', N''Puerto Rico'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f4c7e1f7-cb29-5814-9980-f53cf09fdcf7'', N''international'', N''club'', N''Muaither SC'', N''Qatar'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''026fce76-9036-5c0b-8370-0cad2b10b2d5'', N''international'', N''national_team'', N''Qatar'', N''Qatar'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''54894890-16b4-5f96-9c16-84ffd07eee03'', N''international'', N''national_team'', N''Republic of Ireland'', N''Republic of Ireland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''824c4177-dc77-5c14-afe7-3f793ebbe4cd'', N''international'', N''club'', N''AFC Turris-Oltul'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e24fdcd3-60d1-5cc4-95f5-d119ce056fb3'', N''international'', N''club'', N''AS FC Buzău'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a571fa62-806b-51f1-9582-e74598012f2e'', N''international'', N''club'', N''AS Progresul București'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''43438b38-c935-504e-88fa-da582fbbc3c0'', N''international'', N''club'', N''ASA Târgu Mureș (2008-2018)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93d0ed84-2b83-5e1c-9b59-0089899561f9'', N''international'', N''club'', N''Astra Giurgiu'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6e86e46e-e0eb-5f0b-8840-cdd071334263'', N''international'', N''club'', N''Ceahlăul Piatra Neamț'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c9a7a7f-01df-59df-95e2-c24d59221737'', N''international'', N''club'', N''CFR Cluj'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a4bf04c8-4cb1-5f93-9080-26d4b2028411'', N''international'', N''club'', N''Chimia Râmnicu Vâlcea (1946-2004)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d527a582-5a6d-521a-93ee-1bc0d3d00de1'', N''international'', N''club'', N''Chindia Târgoviște'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cfc37942-758c-5fc6-a501-f471ae0a29d1'', N''international'', N''club'', N''Concordia Chiajna'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1109b386-90b2-5cc5-9d71-7cda78d70e65'', N''international'', N''club'', N''Corona Brașov (2010-2014)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5bd1a7f8-3410-5e3a-bb54-ceb21dbc9c6a'', N''international'', N''club'', N''CS Corvinul Hunedoara'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''67fec3bd-638d-54ba-b487-a02977d4dfe6'', N''international'', N''club'', N''CS Minaur Baia Mare'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''25316f6a-bad6-58a0-b3a3-009aa49a35a6'', N''international'', N''club'', N''CS Mioveni'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e2ae55e5-06b2-5261-96e8-c2607cfe2016'', N''international'', N''club'', N''CS Tunari'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8ea2cc97-50a2-559a-a5b6-8d5abfd35a8c'', N''international'', N''club'', N''CS Turnu Severin'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''204e83ac-e681-56c9-8df3-c891babc2f8b'', N''international'', N''club'', N''CSC 1599 Șelimbăr'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5fe5159-d498-5ccf-9454-f64ae4eb1b18'', N''international'', N''club'', N''CSM Flacăra Moreni'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b2465dbe-a458-590c-87ab-6e0898f7f22d'', N''international'', N''club'', N''CSM Jiul Petroșani'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''94f3af13-a2b2-5a25-bbd6-38cfb1ae6f4f'', N''international'', N''club'', N''CSU Voința Sibiu (2007-2012)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b0a2b905-2c43-56fe-88ba-bd327a4846cd'', N''international'', N''club'', N''Daco-Getica București'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bece4d6a-9a4f-517b-aac6-6ac2a84f9d20'', N''international'', N''club'', N''Dinamo București'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b1099ffc-ed4b-555e-badf-b99ce9b33a76'', N''international'', N''club'', N''Dunărea Călărași'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fa74e9c0-f8fe-5a67-8464-99929804720a'', N''international'', N''club'', N''FC Academica Clinceni'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a82e7cbe-b161-5d3d-abdf-59ddb741d1ec'', N''international'', N''club'', N''FC Argeș Pitești'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''29566687-e8bc-5c94-ace5-f4804340022e'', N''international'', N''club'', N''FC Botoșani'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c704fbdd-653d-5cba-9ba6-ca35d1eea03c'', N''international'', N''club'', N''FC Brașov'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dfdee0c6-35ca-552a-938e-0af3e521ed20'', N''international'', N''club'', N''FC Extensiv Craiova (1949-2013)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''58b16146-04fd-512c-966b-d9154f1068bf'', N''international'', N''club'', N''FC Hermannstadt'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5752b865-2afd-5c52-88c4-af314621b9d5'', N''international'', N''club'', N''FC Petrolul Ploiești'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''849ccb7c-dad4-511e-9af1-21ae8fd658be'', N''international'', N''club'', N''FC Politehnica Iași'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''445af186-26c0-5bac-9493-b3cf95eeb4a8'', N''international'', N''club'', N''FC Severin'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''78f96428-da25-5964-9ffa-47969d6b52e1'', N''international'', N''club'', N''FC Vaslui'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b590c3f-ffc1-55f2-86f7-7dffd158c621'', N''international'', N''club'', N''FC Victoria Brănești (1968-2012)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8763ba95-3630-5c1b-ac84-be74e1e6bd50'', N''international'', N''club'', N''FC Viitorul Constanța (2009-2021)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6db21862-8ce4-52bc-8e99-8a9d4fe77235'', N''international'', N''club'', N''FC Voluntari'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''74a87f3e-01d2-5005-bcdf-eb6f6693fc30'', N''international'', N''club'', N''FCM Bacău'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f326e7a1-3d78-551a-bca3-a04f5691ad22'', N''international'', N''club'', N''FCV Farul Constanța'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5f2eecd6-bc97-589b-8a2b-68b77a5fc7b9'', N''international'', N''club'', N''FK Csíkszereda Miercurea Ciuc'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''903f9a91-e075-58ae-87d4-1310c567eba3'', N''international'', N''club'', N''Gaz Metan Mediaș'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5ccd49f-0674-50bc-8c3f-768725d9458d'', N''international'', N''club'', N''Gloria Bistrița'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''06f7a88e-7464-5978-8dfb-dc27ffd31c2f'', N''international'', N''club'', N''Oțelul Galați'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''43e4a435-2e03-5236-ba46-6ab9b287a54c'', N''international'', N''club'', N''Pandurii Târgu Jiu'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ac3c17dd-f821-5df7-ae97-a897c177443b'', N''international'', N''club'', N''Poli Timișoara'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d07c30cf-e04d-5e14-aa89-2a4e073f6385'', N''international'', N''club'', N''Rapid București'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''da0d2d46-dad1-5f4b-a118-ee55221413d2'', N''international'', N''national_team'', N''Romania'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c94032f-e848-5d20-bc6d-1a896ced811e'', N''international'', N''club'', N''Sepsi Sfântu Gheorghe'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''048947dd-eb2b-5b0d-b4fa-fabb14bdff0b'', N''international'', N''club'', N''Sportul Studențesc București'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3dd2153-2e61-5326-9f2c-0e8f04c3525f'', N''international'', N''club'', N''Steaua București'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d323d415-9053-590e-a08b-b78073869806'', N''international'', N''club'', N''Săgeata Năvodari'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3c7ec4db-8d39-5f79-a03c-5daaefc1cf3a'', N''international'', N''club'', N''U Cluj'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a7605611-e639-552b-8dc8-a731b149040e'', N''international'', N''club'', N''Unirea Slobozia'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4d2efb4d-bf46-556f-91d1-b987b55dd019'', N''international'', N''club'', N''Unirea Urziceni (1954-2017)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cd887c84-77c8-54a5-9a30-0c23f6962f17'', N''international'', N''club'', N''Universitatea Craiova'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5ce6f2d7-03bd-5e3b-a89f-6407708dd485'', N''international'', N''club'', N''UTA Arad'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8abc3b7b-b40b-53ba-be5a-32f322eb4739'', N''international'', N''club'', N''Victoria București (1949-1990)'', N''Romania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''68e87178-67bf-5e30-bca5-e41a8a9af15b'', N''international'', N''club'', N''Akhmat Grozny'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1236c4db-1c93-5086-9d6c-d576a8317d70'', N''international'', N''club'', N''Arsenal Tula'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2deb7884-e9a6-577f-b96a-69f08b8b4669'', N''international'', N''club'', N''Chernomorets Novorosisk'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93ad2583-8fa7-588c-87d3-64e72c3a8392'', N''international'', N''club'', N''Dinamo St. Petersburg'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b76e066b-d845-5288-bd4c-6d6c1c2f1cd4'', N''international'', N''club'', N''Dynamo Moskva'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''50617a6b-ec9f-5d9f-9912-9d0caa0bb036'', N''international'', N''club'', N''FC Akron Tolyatti'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ce1417b2-77fb-50e6-82b1-d24af83ba0c7'', N''international'', N''club'', N''FC Alania Vladikavkaz'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fef121dc-8021-52a1-9b17-b52aecf0fd7d'', N''international'', N''club'', N''FC Amkar Perm'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7158f6d-fef1-50d4-9f74-426acabbc4dd'', N''international'', N''club'', N''FC Anzhi Makhachkala'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''671998eb-aaad-5613-acb0-56439cbec562'', N''international'', N''club'', N''FC Armavir'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''734b81ac-8a84-5d48-a015-c269a6e73f1e'', N''international'', N''club'', N''FC Avangard Kursk'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b07eb8e-faa7-5249-8105-9bf58e0ef28d'', N''international'', N''club'', N''FC Baltika'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b42f8b9-8ee8-5986-a335-03c34c487bba'', N''international'', N''club'', N''FC Chayka'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5be68552-ae15-579d-a29e-2d16f8979eb2'', N''international'', N''club'', N''FC Chertanovo Moskva'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''34626394-b538-5604-9f59-0fc187bb81ef'', N''international'', N''club'', N''FC Fakel Voronezh'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''baf5710b-55b7-5f05-9b2f-a96945a95dc2'', N''international'', N''club'', N''FC Khimki'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''40207a2a-d9b9-5cf3-b9e9-21daa6021966'', N''international'', N''club'', N''FC Krasnodar'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f70a25a-3c7c-5260-b1aa-69199d34a9d3'', N''international'', N''club'', N''FC Kuban'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''94f69b1c-42ce-5c1c-8b89-96b53e717706'', N''international'', N''club'', N''FC Mordovia'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c502d6e-e2fa-58d2-9a13-1f3e8e57000e'', N''international'', N''club'', N''FC Moskva'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''918e431f-aaea-5727-a1e5-a1089283570f'', N''international'', N''club'', N''FC Orenburg'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c05120b3-f933-5a11-991b-44eab747993f'', N''international'', N''club'', N''FC Rostov'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''9fadec1f-a55d-5209-807f-131c2acb4f87'', N''international'', N''club'', N''FC Rubin Kazan'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''30a693ef-acc0-51bb-9c8e-ed7ca7985f56'', N''international'', N''club'', N''FC Saturn Ramenskoye'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7a595e2e-d970-5f08-81c2-81cfe1bc55a5'', N''international'', N''club'', N''FC Sibir Novosibirsk'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2dbd2762-2da9-5d25-a97c-98abdba40d51'', N''international'', N''club'', N''FC Spartak Moskva'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''62550f17-5bf8-5916-8e7a-1aed6e97aba4'', N''international'', N''club'', N''FC Tambov'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''351ba6b5-0e04-500c-a209-3ba6dd13a335'', N''international'', N''club'', N''FC Tekstilshchik Ivanovo'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f1d30cc8-252d-588d-88bd-018779076233'', N''international'', N''club'', N''FC Tekstilshchik Kamyshin'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3c124936-a404-5ff6-866c-1fa2c5f9cd7d'', N''international'', N''club'', N''FC Ufa'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a7960658-8b09-51f8-b7e9-7d82ef2e5e05'', N''international'', N''club'', N''FK Dynamo Makhachkala'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''43b6061f-b2aa-5fd3-b643-ffac688624db'', N''international'', N''club'', N''Lokomotiv Moskva'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''566224e9-401a-568e-b373-4c71226e70bb'', N''international'', N''club'', N''Luch Energia Vladivostok'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8bafc94e-acf5-5bdc-924b-21d2c152e7af'', N''international'', N''club'', N''Neftekhimik Nizhnekamsk'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''40a03161-ad23-5380-ac6c-ab6399f2db47'', N''international'', N''club'', N''Pari Nizhny Novgorod'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3721b1db-adcf-51ce-9a8a-cea97a50669a'', N''international'', N''club'', N''PFC CSKA Moskva'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f9cc9504-1301-57ec-b79d-fcf149049350'', N''international'', N''club'', N''PFC Krylya Sovetov Samara'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c313bb31-3408-5c6c-85da-3de32b7b3f42'', N''international'', N''club'', N''PFC Sochi'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2ff2ab96-92c3-557d-82e2-7bf95b67b049'', N''international'', N''club'', N''Rotor'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f0f418bd-19f6-5f50-91fb-36cbb0781dc5'', N''international'', N''national_team'', N''Russia'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c1748ae-46cd-58da-896e-f06179a4e5ab'', N''international'', N''club'', N''Shinnik'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5dbc8614-e126-53db-99be-c9743074039c'', N''international'', N''club'', N''SKA Khabarovsk'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb6181fc-4cb9-5fa7-a5e3-3e510dc54b38'', N''international'', N''club'', N''Sokol'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a0514bf0-9e0f-544e-a00e-9fc3e309b697'', N''international'', N''club'', N''Spartak Nalchik'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8920ca0-e297-596e-90f0-6c4fb9f2152c'', N''international'', N''club'', N''Terek Grozny'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ae59e78f-b8a3-5994-887f-7156a4cb3a4b'', N''international'', N''club'', N''Tom Tomsk'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a22fedf-991f-5896-9d1b-a097c036c6f3'', N''international'', N''club'', N''Torpedo Metallurg Moskva'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b4e35181-494d-5701-a465-effb4f3b15ac'', N''international'', N''club'', N''Torpedo Moskva'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cd760d94-d419-5784-8e4a-9f38c3dd833e'', N''international'', N''club'', N''Tosno'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e166b6ce-1d3e-50ee-bf16-ba938788c708'', N''international'', N''club'', N''Ural Yekaterinburg'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''94c414d7-4ce3-58a8-a84a-a7d98dd3322b'', N''international'', N''club'', N''Uralan'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''53f0f8f5-177a-5820-8691-38a7033b8b4f'', N''international'', N''club'', N''Vladikavkaz'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''67cea497-8810-59a3-90f1-99af35dc24b2'', N''international'', N''club'', N''Volga Nizhnii Novgorod'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''253ebded-f5f3-5a58-bdf9-2d8edc62b895'', N''international'', N''club'', N''Volgar-Astrakhan'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''88758323-faf1-517c-90d8-a64492383046'', N''international'', N''club'', N''Yenisey'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''599708a9-c5ad-5d95-b4ad-861cf3df2508'', N''international'', N''club'', N''Zenit St. Petersburg'', N''Russia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''58dae3c3-4b19-53f1-b0e2-e21564078003'', N''international'', N''national_team'', N''Rwanda'', N''Rwanda'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''86a2c3e0-78c6-5f04-addb-77fab0e7c773'', N''international'', N''national_team'', N''Saint Kitts and Nevis'', N''Saint Kitts and Nevis'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7a9c7953-e2df-5232-934c-644630f179e2'', N''international'', N''national_team'', N''Saint Lucia'', N''Saint Lucia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24ca99ce-9609-53d3-a067-61b8bcb83434'', N''international'', N''national_team'', N''Saint Vincent and the Grenadines'', N''Saint Vincent and the Grenadines'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0acc6581-04cf-5a5a-9d47-e646fc4e2500'', N''international'', N''national_team'', N''Samoa'', N''Samoa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d0825e38-66f2-5302-9c0b-b5920af4d522'', N''international'', N''national_team'', N''San Marino'', N''San Marino'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''708eb476-ab16-58d7-8c3e-0ba448e84509'', N''international'', N''club'', N''Abha'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''45761d10-00bd-5c98-b7e0-ccb13b0654a7'', N''international'', N''club'', N''Al Batin FC'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''ef35993c-f1f0-5c9b-a409-5f19f9124a6b'', N''international'', N''club'', N''Al Qadsiah FC'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''db9dfbf1-dad2-56e0-86a5-26f154635c6f'', N''international'', N''club'', N''Al-Ahli'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a8a0102a-7ccc-5037-87bb-cf515aaaba49'', N''international'', N''club'', N''Al-Ettifaq'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe715c41-7dd7-5048-ac53-6afd0b14fe0b'', N''international'', N''club'', N''Al-Fateh'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0781a23d-d699-590b-b380-39c5e6e263e2'', N''international'', N''club'', N''Al-Fayha'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''39eb5b37-2c15-5467-b842-32c1103800c8'', N''international'', N''club'', N''Al-Hazem'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''42629c3e-8b0b-54c4-9065-34709b70edfe'', N''international'', N''club'', N''Al-Hilal'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''233d41f3-8b74-5983-8c89-2f4a74e7d634'', N''international'', N''club'', N''Al-Ittihad'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb4bbc36-776a-543f-9bb0-8083d101f1b1'', N''international'', N''club'', N''Al-Jandal'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0a14a30-84e2-5082-a06b-a109993fb1ad'', N''international'', N''club'', N''Al-Khaleej'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3725a3dd-50b9-5f03-9a83-40008b3d5f04'', N''international'', N''club'', N''Al-Nassr'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8e00cf29-f764-53a4-ae97-e5b2cb71e4f9'', N''international'', N''club'', N''Al-Okhdood'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''03775ad4-827f-516c-91c2-2d61ff5078f4'', N''international'', N''club'', N''Al-Raed'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''17deee99-96c2-5737-b1d8-06bef1533531'', N''international'', N''club'', N''Al-Riyadh'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''50c96574-869b-5243-9d0e-523c1149abdf'', N''international'', N''club'', N''Al-Shabab'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b29f9be7-b2ec-5bda-91f7-5684718db267'', N''international'', N''club'', N''Al-Taawoun'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cd3b023c-1547-5aa8-9f52-87f109a24793'', N''international'', N''club'', N''Al-Tai'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bddf6d1c-6475-550d-bb9f-a21c0994ed46'', N''international'', N''club'', N''Al-Wehda'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66dc3389-4f0f-50db-b2d7-b31477e585dc'', N''international'', N''club'', N''Damac'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a514207-3502-5194-bf9a-610e59c612d6'', N''international'', N''national_team'', N''Saudi Arabia'', N''Saudi Arabia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c83bf2a3-9dbb-5e82-847c-b6031b1dbb68'', N''international'', N''club'', N''Aberdeen FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2f47cf8e-9545-55c5-a6fa-164e591c7423'', N''international'', N''club'', N''Airdrieonians'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ee2f8a46-ce19-5206-83e8-079a22212e11'', N''international'', N''club'', N''Albion Rovers'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc9fc489-7d69-5e0a-ad70-b1f428c7710a'', N''international'', N''club'', N''Alloa Athletic'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fd2f62ea-af06-5e2e-9a7f-27864ad4da50'', N''international'', N''club'', N''Annan Athletic'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3b5a5e7-859a-5c4e-b9bb-5969f171af79'', N''international'', N''club'', N''Arbroath'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1905053f-1ccb-5623-85c4-e81c5cd4d256'', N''international'', N''club'', N''Ayr United'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''047c1a7e-675f-5208-92c0-d3a97af077ea'', N''international'', N''club'', N''Bonnyrigg Rose'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21c3063a-062b-5608-9f42-271ff30a2b22'', N''international'', N''club'', N''Brechin City'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''62ad6292-7107-5330-a910-2f1abc25f23b'', N''international'', N''club'', N''Celtic FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1dcfc382-8aab-56fc-9c2d-2e70ac0c25f3'', N''international'', N''club'', N''Clyde'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''20a1d43d-79d0-54d6-a8b7-066158ca9bda'', N''international'', N''club'', N''Clydebank FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9589fad5-90e5-510d-9757-affa7f6264c4'', N''international'', N''club'', N''Cove Rangers FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4dd251cb-99a2-581d-a111-2a500b1cabe7'', N''international'', N''club'', N''Cowdenbeath'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ba2b8efc-e21a-5ba6-a255-5f6c8291abaf'', N''international'', N''club'', N''Dumbarton'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d4118c99-fa42-5937-9745-3cb984341120'', N''international'', N''club'', N''Dundee FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21cdb9a8-7282-55b2-bd6e-11360cbb508b'', N''international'', N''club'', N''Dundee United'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''157ad75b-0905-53aa-bbfe-b20dec0cb402'', N''international'', N''club'', N''Dunfermline Athletic'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''11c19615-c054-5e24-b54e-9ca0a1106ead'', N''international'', N''club'', N''East Fife'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e5dc3457-520b-5d2e-8ae3-609bcdc96121'', N''international'', N''club'', N''East Kilbride FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dc844cde-e3de-59dd-a57f-5e1fbfa26524'', N''international'', N''club'', N''East Stirlingshire FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''28112ca8-9da4-56c3-a532-fd7d1cfa87c4'', N''international'', N''club'', N''Edinburgh City'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''5934acf2-89ff-54fe-a654-f4b06685a08c'', N''international'', N''club'', N''Elgin City'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8bc55a4-408b-5c17-8c8f-f7be3e3c5272'', N''international'', N''club'', N''Falkirk'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''37ad6e82-4e92-5fb7-b8eb-f501198051e6'', N''international'', N''club'', N''FC Spartans'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93ac281a-0960-5046-82ec-840eb5245bd4'', N''international'', N''club'', N''Forfar Athletic'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa806326-37ba-5bc0-ab19-cb36c920dd04'', N''international'', N''club'', N''Greenock Morton'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''873f07cf-83d9-513c-b63c-5127c564b3ce'', N''international'', N''club'', N''Gretna FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''588f3ec1-9a1f-5bc6-9e73-58a408aa04a2'', N''international'', N''club'', N''Hamilton Academical FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0df6e647-b918-5980-a1df-76d616a3688f'', N''international'', N''club'', N''Heart of Midlothian FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''15f7c0cf-30d1-57a0-91c5-df24fbae4d6f'', N''international'', N''club'', N''Hibernian FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a8f0f9ef-a8c3-550b-a882-4e82469d818d'', N''international'', N''club'', N''Inverness Caledonian Thistle'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fc48d51d-e600-58d9-9ec6-b3bb29029162'', N''international'', N''club'', N''Kelty Hearts FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6392117b-cc2a-5f51-98dd-388ed51a7dbb'', N''international'', N''club'', N''Kilmarnock FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9b89783-7ba6-5bc6-ac51-e45637b804da'', N''international'', N''club'', N''Livingston FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''76e545e2-0838-594e-8f44-0cf11e9ef53b'', N''international'', N''club'', N''Montrose'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fd885ce1-7d5b-56ee-87bb-4ceffe61332a'', N''international'', N''club'', N''Motherwell FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6daa57ae-15cb-501d-8f43-aee01ed11244'', N''international'', N''club'', N''Partick Thistle'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''38ab59f2-847f-5124-9037-55613cc1aaec'', N''international'', N''club'', N''Peterhead'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''71dcb7fe-4de9-5ebd-bdbd-7233bf50e41e'', N''international'', N''club'', N''Queen of the South'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1188ec9c-1f0f-5522-afe9-5b0ce3babf7f'', N''international'', N''club'', N''Queen''''s Park'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4246b731-63a7-5239-89b8-6d4862d0a080'', N''international'', N''club'', N''Raith Rovers'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d404b06b-d378-5106-9a57-49b4035fa52a'', N''international'', N''club'', N''Rangers FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f4845138-491c-563f-a56f-c9eb767909ae'', N''international'', N''club'', N''Ross County FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fdcee026-1ff9-52f2-88bb-567898296575'', N''international'', N''club'', N''Saint Mirren FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''46578b50-6e44-52c0-86be-ffdcc0cb30ba'', N''international'', N''national_team'', N''Scotland'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a72d3328-48ab-5061-8212-915915e5a925'', N''international'', N''club'', N''St Johnstone FC'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ed44dbd8-616a-5bff-8a7f-3eaf9ab8deb6'', N''international'', N''club'', N''Stenhousemuir'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''58bdbc23-8df9-56a8-aae3-1d57d4735268'', N''international'', N''club'', N''Stirling Albion'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8b0148d-1eeb-5ad2-81e9-b51066d33372'', N''international'', N''club'', N''Stranraer'', N''Scotland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''667e1446-6ade-55df-b66d-279f3296d497'', N''international'', N''national_team'', N''Senegal'', N''Senegal'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7cedab14-51df-5ba1-990e-2ce7e5b14bf0'', N''international'', N''club'', N''Bačka Topola'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6fed838e-bc07-51c1-aa98-1e9bfde3feb2'', N''international'', N''club'', N''FK Banat Zrenjanin (2006-2016)'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e51dd6f8-566b-545a-9869-212d774d788d'', N''international'', N''club'', N''FK Bežanija'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5320f10-df53-5eba-87a6-63579e6cd47b'', N''international'', N''club'', N''FK Borac Čačak'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ea7fd9d3-7d21-5ffe-a7de-8cad5fd859e9'', N''international'', N''club'', N''FK Hajduk Kula (1925-2013)'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''52c8f250-0655-5582-95f7-fff53d85b532'', N''international'', N''club'', N''FK Javor Ivanjica'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19c4333f-6258-5b7e-a1ed-8bbb07b2e462'', N''international'', N''club'', N''FK Jedinstvo Ub'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa4bc650-8f19-539e-887f-2c56ffb0fec6'', N''international'', N''club'', N''FK Novi Beograd'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9bf3bf23-2a27-56fd-b297-3af1c59f9293'', N''international'', N''club'', N''FK Novi Pazar'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c3e966c-6974-5c70-9865-561d48decc3c'', N''international'', N''club'', N''FK Obilić (1924-2015)'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''431c0f76-c0ab-5326-9e5a-3b326dff6fc5'', N''international'', N''club'', N''FK Partizan Belgrade'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18d92a4a-3b59-53c9-9751-c67f2bf309c7'', N''international'', N''club'', N''FK Proleter Novi Sad'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31357bf5-b4ba-5633-b042-e889ee6332aa'', N''international'', N''club'', N''FK Rad Belgrade'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''e4ac0cbc-ba05-512f-8c9e-588cc7a288ae'', N''international'', N''club'', N''FK Radnički 1923'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66063b6a-da3c-5dbe-85a9-5e24281c3743'', N''international'', N''club'', N''FK Radnički Niš'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''86366e0a-e60e-5c59-944d-290631d01e40'', N''international'', N''club'', N''FK Sevojno (1950-2010)'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''439beeea-00bc-5660-a0f8-3fa6362ee04b'', N''international'', N''club'', N''FK Sloboda Užice'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1af4f3eb-5983-5866-81a0-24eb5edb8d87'', N''international'', N''club'', N''FK Smederevo'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a88be19-1f60-56df-8c04-84253a84b3a8'', N''international'', N''club'', N''FK Tekstilac Odžaci'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8d7f73d0-2d9a-5b21-acae-a0a4e0639926'', N''international'', N''club'', N''FK Vojvodina'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3b3eee95-1e2e-556a-9d4f-f074192836db'', N''international'', N''club'', N''FK Čukarički'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b7befde5-c76a-55cb-8fed-3d7196db1ed3'', N''international'', N''club'', N''FK Železničar Pančevo'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''57e1ad23-b5f5-55f9-b11b-5f034a8c8c61'', N''international'', N''club'', N''OFK Beograd'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''63ab6f03-6bb5-54b4-adf2-6909d0138cfb'', N''international'', N''club'', N''OFK Bečej 1918'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0e33b546-0409-5bea-b7f6-10ed7a0e69d4'', N''international'', N''club'', N''Red Star Belgrade'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c128d648-2778-5b82-867f-b1e50e567259'', N''international'', N''national_team'', N''Serbia'', N''Serbia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7cbf0c8a-d502-5223-981f-d1a1694ab9b5'', N''international'', N''national_team'', N''Seychelles'', N''Seychelles'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''023f3cc5-087a-5ff8-9b6a-8e3faa037712'', N''international'', N''national_team'', N''Sierra Leone'', N''Sierra Leone'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ad52e33-d5c8-52fa-96d6-707ce024b6a8'', N''international'', N''national_team'', N''Singapore'', N''Singapore'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2029f667-7a3d-5109-b5a8-98e7c83c90b0'', N''international'', N''club'', N''1. FC Tatran Prešov'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8909cd8a-fa46-559f-8081-10fc0903ec9f'', N''international'', N''club'', N''FC Košice'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f5cc0f3f-f4b7-5843-84cf-2892f46da0bf'', N''international'', N''club'', N''FC Lokomotíva Košice'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d9a5f73c-fc55-57ab-92ee-30a4b171b4af'', N''international'', N''club'', N''FC Petržalka'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''41042219-5576-53c2-ae11-4218c41080f1'', N''international'', N''club'', N''FC Senec (1994-2008)'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93d1d3b7-3aa6-59fa-989c-0b9fa5088258'', N''international'', N''club'', N''FC Spartak Trnava'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cc45d3f8-290e-5e17-9d19-f6daab134778'', N''international'', N''club'', N''FC VSS Košice (1952-2017)'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''736e0012-ff7f-5132-8fef-ec24acd9bfab'', N''international'', N''club'', N''FK Humenné'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7424f287-2417-5098-a726-df50ca6ac81d'', N''international'', N''club'', N''FK Inter Bratislava'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3fc3464a-e4ca-545b-bdc8-3da10f1e8fdd'', N''international'', N''club'', N''FK Pohronie'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a819eb1-736c-532a-97fd-87bd8fc726e4'', N''international'', N''club'', N''FK Poprad'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0f943e4d-0509-5e77-aa53-4dfba701c923'', N''international'', N''club'', N''FK Železiarne Podbrezová'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''65cd2567-89e5-5a2d-bb16-3479a7d2348f'', N''international'', N''club'', N''KFC Komárno'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c3ef758a-5c86-59e0-961b-0608cd397595'', N''international'', N''club'', N''MFK Skalica'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7d6584a-92c1-5b04-bb91-9f1f6b7c2571'', N''international'', N''club'', N''MŠK Považská Bystrica'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21b1fe55-5cf1-5d3a-be1c-eb04166fc9ac'', N''international'', N''club'', N''MŠK Púchov'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ef6f98ec-00cb-5c8c-9958-84fc8ef636d6'', N''international'', N''national_team'', N''Slovakia'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7a19a4d0-480f-5795-be6c-0f949a57a618'', N''international'', N''club'', N''ŠK Slovan Bratislava'', N''Slovakia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b9619094-09c1-5f4a-a03b-452852b7c967'', N''international'', N''club'', N''MNK Izola'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9e7c0116-2c42-56f4-9cca-e6e6897d4404'', N''international'', N''club'', N''ND Beltinci'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2208d9db-f1ee-5538-acb7-2c2a25bda8c3'', N''international'', N''club'', N''ND Mura 05 (2005-2013)'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8f6fd3ad-b6ba-5afd-ba76-e9d2e1569ad5'', N''international'', N''club'', N''ND Primorje'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''434050c4-49ae-5f78-9fc3-58ec892e997c'', N''international'', N''club'', N''NK Bistrica'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24768db1-5284-5455-9c9a-6f8320123bc1'', N''international'', N''club'', N''NK Bravo'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''350a2a70-52e2-5c1b-b8ae-ee9c0e794b1f'', N''international'', N''club'', N''NK IB Ljubljana'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4490ca86-ffe8-50b6-8ced-af8f05d7f236'', N''international'', N''club'', N''NK Izola (1923-1996)'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''35843c65-65c4-5b12-bf35-d4439bac6830'', N''international'', N''club'', N''NK Krško'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''660e309c-be71-58dd-9bab-c2b69aa39b8b'', N''international'', N''club'', N''NK Maribor'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c4355472-6873-53df-9c01-18fe10b5e61d'', N''international'', N''club'', N''NK Mura (1924-2005)'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''58fcc466-1e3e-5adb-9833-8d1dcbdfcd2d'', N''international'', N''club'', N''NK Nafta 1903'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5ae41ebf-d48e-5b1b-ac0e-5fa9395dff64'', N''international'', N''club'', N''NK Olimpija Ljubljana'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8d4e24a-28bd-51f1-bdaf-c8eefb95b097'', N''international'', N''club'', N''NK Primorje (1924-2011)'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''34f3c549-0eb8-51a7-8c68-23c6aa14a22e'', N''international'', N''club'', N''NK Rogaška'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a500bf48-4c4c-562b-ab17-b07fa106ffb3'', N''international'', N''club'', N''NŠ Mura'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7a1f52a2-8237-590e-8d6f-df9954d4d17d'', N''international'', N''national_team'', N''Slovenia'', N''Slovenia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''55b40c1f-ae9b-5082-8ccf-f3c16e3083cb'', N''international'', N''national_team'', N''Solomon Islands'', N''Solomon Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de5ec6c5-f74a-511c-9ab9-576cffb3a046'', N''international'', N''national_team'', N''Somalia'', N''Somalia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''daca8ff1-3adf-5809-a64f-a385d2b89e08'', N''international'', N''club'', N''AmaZulu Durban'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''61d29344-cd24-5440-a303-7a4f0f6ce5be'', N''international'', N''club'', N''Baroka'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f5e05ca8-16e7-5087-acd1-3e451de58b59'', N''international'', N''club'', N''Bidwest Wits'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a38b2664-056e-5c40-ab11-96bcecf59a33'', N''international'', N''club'', N''Black Leopards'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''03ff867b-ba4c-5eb6-9128-293a7e95963b'', N''international'', N''club'', N''Bloemfontein Celtic'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3e9740bd-1abb-5bf5-ae1b-f85a013d3ce4'', N''international'', N''club'', N''Cape Town City'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''885bd3fe-0962-5455-8c4e-8392e1f85230'', N''international'', N''club'', N''Cape Town Spurs'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''572b948f-10e5-59b7-b9be-a8a06c099a1c'', N''international'', N''club'', N''Chippa United'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''35a1d818-658e-5d76-9e45-10efca2b5e3f'', N''international'', N''club'', N''Golden Arrows'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''67355a86-4415-5867-84f0-3d9f915efb1e'', N''international'', N''club'', N''Highlands Park'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''92c4a5cd-f40d-56dc-8d24-03d438e33c61'', N''international'', N''club'', N''Kaizer Chiefs'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''661e2567-f451-5980-98ce-925d96db0f22'', N''international'', N''club'', N''Mamelodi Sundowns'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''46a2653e-75fc-5e6a-bf54-366b8059ca2f'', N''international'', N''club'', N''Maritzburg United'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cc13f6cc-9b2e-57dd-9be0-ac09757cc4f1'', N''international'', N''club'', N''Moroka Swallows'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''08855814-fa48-5e7d-b717-817f956b0c44'', N''international'', N''club'', N''Orlando Pirates'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5994b1cc-20bc-5d0f-a4fc-b17afd27a37f'', N''international'', N''club'', N''Polokwane City'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9e0d848f-7756-5a45-ba42-bc0e4bd546a4'', N''international'', N''club'', N''Richards Bay FC'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6ced329c-7a86-5c12-86a8-f3165135e14e'', N''international'', N''club'', N''Royal AM'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''76b95618-3498-528a-bc0f-f9f5cb23d18b'', N''international'', N''national_team'', N''South Africa'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2e696bf6-3de9-51db-83df-bfa24eda7a51'', N''international'', N''club'', N''Stellenbosch United'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''87cf90d9-2e0e-5233-b5b8-441f568d03ba'', N''international'', N''club'', N''SuperSport United'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''399f7bb9-09ac-52a8-a591-0bc00fcab23c'', N''international'', N''club'', N''TS Galaxy FC'', N''South Africa'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''030a4a3e-a709-5297-b963-d62366ca7eae'', N''international'', N''club'', N''Busan I''''Park'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cdbc38fd-ae77-5d74-b8c9-1d8fada5da16'', N''international'', N''club'', N''Chunnam Dragons'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1f7f6ee8-c46f-519a-9301-1a71e64da980'', N''international'', N''club'', N''Daegu FC'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6db7d89a-4706-526c-be25-66a61241b36f'', N''international'', N''club'', N''Daejeon Citizen'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''79901e3d-600c-5d9f-a1ae-85778a0bd9de'', N''international'', N''club'', N''FC Seoul'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit))');
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] OFF;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] ON;
    EXEC(N'INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''83d944c8-33a3-58c9-903b-967cabe550eb'', N''international'', N''club'', N''Gangwon FC'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bdb61c6c-3347-5af5-8ef1-74e47fd52fef'', N''international'', N''club'', N''Gwangju FC'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eff4474c-8729-581f-803a-707d64b5faa2'', N''international'', N''club'', N''Gyeongnam FC'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e4d7ab04-0f3c-5830-b695-505d1b7ab9dd'', N''international'', N''club'', N''Incheon United'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5ea05bf7-c915-5a23-a007-266f1a3692e0'', N''international'', N''club'', N''Jeju United'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8b0f4092-427b-5fab-8a27-efb0ff48a095'', N''international'', N''club'', N''Jeonbuk Motors'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''641de9eb-a8f0-5680-8b1c-cd4c29f302e4'', N''international'', N''club'', N''Pohang Steelers'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''864bbdcb-af22-5986-846b-c1f67bc39735'', N''international'', N''club'', N''Sangju Sangmu'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''135fb89a-41a2-5c82-a7c3-b717f4e7396d'', N''international'', N''club'', N''Seongnam Ilhwa Chunma'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''07866a33-214d-502c-9839-11c4b7224c8d'', N''international'', N''national_team'', N''South Korea'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c16bd93e-e9d6-514c-9651-731377633253'', N''international'', N''club'', N''Suwon Bluewings'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''761442a0-a37d-504c-8488-3f52118311fb'', N''international'', N''club'', N''Ulsan HD FC'', N''South Korea'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3930620-2fae-59d9-9657-bb729785497f'', N''international'', N''national_team'', N''South Sudan'', N''South Sudan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31baf2e6-23bb-5965-8bdf-76522c899125'', N''international'', N''club'', N''AD Alcorcón'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''247c8e35-9916-55f6-afe1-bf0ceadf1509'', N''international'', N''club'', N''Albacete Balompié'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''776e1045-d8a1-5a42-8aae-30fc5e8426a1'', N''international'', N''club'', N''Algeciras CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a061dbae-377e-51f3-bb22-b48567fe2265'', N''international'', N''club'', N''Alicante CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5071f0aa-ba67-530b-ace7-66fd75c61bab'', N''international'', N''club'', N''Athletic Club Bilbao'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dd7b402f-e1cf-5e73-b20f-ddc51eef9c74'', N''international'', N''club'', N''Atlético Madrid'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b08a5795-747c-5ca6-941c-638d5d7cc3ed'', N''international'', N''club'', N''Bergantiños FC'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01a9b338-56e1-5cfa-9790-62d6c04dff15'', N''international'', N''club'', N''Burgos CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''be367a47-9616-583d-8a61-42b09659e6b2'', N''international'', N''club'', N''CA Antoniano'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a5dc457b-12d7-59f7-ae68-03188c957761'', N''international'', N''club'', N''CA Osasuna'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''129ce0a0-2cd4-5af4-b2df-491a5685b14a'', N''international'', N''club'', N''CD Alcoyano'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''502edf17-4c39-51fd-ad4c-5dedf32806f1'', N''international'', N''club'', N''CD Atlético Baleares'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b5f85c0c-cf64-56c7-9f2e-b01befb82223'', N''international'', N''club'', N''CD Badajoz'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca464197-4f59-5661-bc96-f644366fdd5b'', N''international'', N''club'', N''CD Becerril'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''763ca4e7-1189-57bd-94c6-aadf2cd99dd7'', N''international'', N''club'', N''CD Calahorra'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b99a22e-6627-5da7-b23c-2bc9e4adbba0'', N''international'', N''club'', N''CD Castellón'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''76c99758-8848-53a4-ac7c-43ae034a16bf'', N''international'', N''club'', N''CD Ebro'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5cbf7be8-deae-5739-b72c-3a176e7432e0'', N''international'', N''club'', N''CD El Álamo'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''02b8acc5-82be-5a7d-b735-1d7c68a798eb'', N''international'', N''club'', N''CD Eldense'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''20afd839-0c1f-5d06-b125-51709fd3fd85'', N''international'', N''club'', N''CD Guadalajara'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c06c64ec-9a15-50b8-8f93-2a3144cf0182'', N''international'', N''club'', N''CD Logroñés'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe358d36-ce56-5638-91a7-b1f7cb6f5e88'', N''international'', N''club'', N''CD Mirandés'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e88ca532-8af3-5f96-ac71-ec737323f9ee'', N''international'', N''club'', N''CD Peña Azagresa'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bcf25b65-3492-5ffb-a362-335a2132a22c'', N''international'', N''club'', N''CD Tenerife'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b0b8f1d3-31c0-5d5b-bceb-8ef4ebf4ebb7'', N''international'', N''club'', N''CF Badalona'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''02baa84a-7c13-521a-bf20-b376f88dbc0d'', N''international'', N''club'', N''CF Ciudad de Murcia'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12ffecd7-a449-5a93-8f8f-e670fdac5d89'', N''international'', N''club'', N''CF Extremadura (-2010)'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb4febae-f7a8-5021-aff0-7dbc902e6522'', N''international'', N''club'', N''CF Fuenlabrada'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4318f57b-f8c5-5ac0-8296-984afa3e256b'', N''international'', N''club'', N''CF Illueca'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''b61e4bf6-69ba-5df1-b4d1-59878d6cc2e5'', N''international'', N''club'', N''CF Lorca Deportiva'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''596fd5c8-4998-5f69-be8d-e4af456202ce'', N''international'', N''club'', N''CF Rayo Majadahonda'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ccd80030-fd9b-58d7-a6d4-de554f9b10cb'', N''international'', N''club'', N''CF Reus'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''56fc3286-dd33-562a-89cf-31a7b2cc74d3'', N''international'', N''club'', N''CF Villanovense'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9443f4f4-473a-572a-8756-0445f3f6d495'', N''international'', N''club'', N''Club Marino Luanco'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e10e22e1-41aa-569c-ac9c-2dffb7d6c7df'', N''international'', N''club'', N''Comillas CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2bd16feb-ca44-5901-abe4-f496c3b27a8a'', N''international'', N''club'', N''CP Mérida'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8c6eafbb-cc2c-590a-8ec5-5d57871ab00a'', N''international'', N''club'', N''Cultural Leonesa'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a0aa2e63-daa8-5101-945c-9a9e952bad6e'', N''international'', N''club'', N''Cádiz CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f63f0a39-fb7b-5527-9242-2fd75a07e39c'', N''international'', N''club'', N''Córdoba CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c98deadd-d166-5d45-9f61-da9f4041b6d4'', N''international'', N''club'', N''Deportivo Alavés'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a844fb4-6e3a-5795-a9d2-2fa16a509a9c'', N''international'', N''club'', N''El Palmar CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d5375895-5bf0-5dfe-8c23-165babbe9179'', N''international'', N''club'', N''Elche CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d9943fb-0d4e-5b97-ab96-ab864e049fa2'', N''international'', N''club'', N''Extremadura UD'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''215c3797-a35e-5d5c-91b7-1f73f66b261a'', N''international'', N''club'', N''FC Barcelona'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9c9a6d3-1bee-54cf-a4c1-4af68c15c1da'', N''international'', N''club'', N''FC Cartagena'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a573223-9a66-5164-9ced-cbd0de6334d6'', N''international'', N''club'', N''Getafe CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''710e0e96-323b-555c-a09f-0d4d27432088'', N''international'', N''club'', N''Gimnàstic Tarragona'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f8196d81-3a44-539f-81fd-b235ba5d3761'', N''international'', N''club'', N''Gimnástica Segoviana'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ea640cb7-e6fc-5410-92d0-11dcb46497cf'', N''international'', N''club'', N''Girona FC'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa0b9f63-cd2a-5ec8-8444-a535f52e82b2'', N''international'', N''club'', N''Granada 74'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21928168-3901-5b0d-ac67-f52695250fd1'', N''international'', N''club'', N''Granada CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''298fe435-bc7f-589d-81a5-36b63ebdc9b3'', N''international'', N''club'', N''Hércules CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c5f53b6c-f414-50bf-b429-2bfcfd7ca337'', N''international'', N''club'', N''Levante UD'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cffbfcfd-e85a-5216-806c-7e039f51bb45'', N''international'', N''club'', N''Lleida Esportiu'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''58fd4ceb-d81c-5e99-ad3c-28c972a08a83'', N''international'', N''club'', N''Lorca FC (2003-2022)'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''64f940b6-592a-5564-bc67-8ce6f31740cb'', N''international'', N''club'', N''Málaga CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5236f644-81b3-56f7-bb8a-5edbdb01d388'', N''international'', N''club'', N''Mérida AD'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6f809784-dce0-5b80-b20d-6fa930ca9987'', N''international'', N''club'', N''Ontinyent 1931 CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''355c153c-8d18-52bd-99ed-caf359c0181e'', N''international'', N''club'', N''Ontinyent CF (1947-2019)'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bd16fee1-3599-5722-95b5-db8c2e48a906'', N''international'', N''club'', N''Racing Ferrol'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c8ee88b8-b723-5364-ab16-286355681544'', N''international'', N''club'', N''Rayo Vallecano'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''518cc64e-51ff-5f0b-ad21-fb2d9dc84e62'', N''international'', N''club'', N''RC Celta Vigo'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a369407-3d90-5a18-90c3-406737e4b8c2'', N''international'', N''club'', N''RCD Espanyol'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b9ec077b-4dd1-594c-9749-3e64ea367b9e'', N''international'', N''club'', N''RCD La Coruña'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a08f75ba-66fd-5567-93b9-1ac4057f5cca'', N''international'', N''club'', N''RCD Mallorca'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b100858d-9a20-50a4-be20-3d1b1be4daf7'', N''international'', N''club'', N''Real Betis'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''eb883c94-fe74-595c-a0b6-f47a3637a54d'', N''international'', N''club'', N''Real Jaén CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a6a1d53-0f16-5171-aa7a-d1cede1c7b17'', N''international'', N''club'', N''Real Madrid'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf1a2457-9dda-5680-984f-e0899fb342e7'', N''international'', N''club'', N''Real Murcia CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b989e9ee-4abc-53b0-a6e6-28d14954ec65'', N''international'', N''club'', N''Real Racing Santander'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0f1967d2-4733-5000-a70a-a7b640f2b9fa'', N''international'', N''club'', N''Real Sociedad'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''56081dfd-f791-5666-9b8f-2c5793a89ad8'', N''international'', N''club'', N''Real Zaragoza'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a3339f32-7d30-5acc-8f1d-9f5fc0661e89'', N''international'', N''club'', N''SD Amorebieta'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ea9cb34b-7036-5e86-b26a-ebb61d8dbd60'', N''international'', N''club'', N''SD Compostela'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''086d2472-7e4d-527a-9065-7d5587d7734a'', N''international'', N''club'', N''SD Eibar'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''74464d9e-adf9-53a7-83f2-f2cd3a8ca957'', N''international'', N''club'', N''SD Huesca'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ebd090d7-4581-587d-8bd4-210540d015cd'', N''international'', N''club'', N''SD Logroñés'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b104ed6-b211-53c2-a3e3-b3034ba30ab8'', N''international'', N''club'', N''Sevilla FC'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''606e596e-113d-5a5f-92d1-c99f963a9b14'', N''international'', N''national_team'', N''Spain'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''99befdbb-34fa-58e1-9dd6-ca09082a4b17'', N''international'', N''club'', N''Sporting Gijón'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fb64d16c-3bd5-5342-b893-0dd15684c6e4'', N''international'', N''club'', N''Tolosa CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''024526e8-0c9a-5563-912b-6977630b5ab8'', N''international'', N''club'', N''UCAM Murcia'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3bbe0006-e759-5b9b-85bb-8d434fdccedc'', N''international'', N''club'', N''UD Almería'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''db0089e3-99fe-5072-8260-d7e4bb87b410'', N''international'', N''club'', N''UD Las Palmas'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b29cbfb8-d4ea-55c4-88ba-fea78277458d'', N''international'', N''club'', N''UD Logroñés'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''85006fb2-a5c1-5434-9dc1-a8fb8510130a'', N''international'', N''club'', N''UD Melilla'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''84b3148b-cc2e-576b-af24-5d4e71834a37'', N''international'', N''club'', N''UD Socuéllamos'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''898a6c18-0c59-51d0-b323-5d5f32cd52ff'', N''international'', N''club'', N''UE Lleida (1939-2011)'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1111f21e-2864-5181-87a7-5bb52f591702'', N''international'', N''club'', N''UE Sant Andreu'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bcdd5d01-8a5e-50e9-8c8a-423a21ef8144'', N''international'', N''club'', N''UM Escobedo'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73be4ed4-7ac9-55cd-aa7e-31e13ca7b214'', N''international'', N''club'', N''Union Mutilvera'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e62a3ba9-d232-5ca4-a56f-0e85e35484cb'', N''international'', N''club'', N''Universidad Las Palmas'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''552f1100-85f5-50d6-bae4-5943762c4691'', N''international'', N''club'', N''Valencia CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9d8890a-280f-55cf-ad46-c23e262eac41'', N''international'', N''club'', N''Villarreal CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d2500733-77c6-5106-b8e2-754970bb21d2'', N''international'', N''club'', N''Zamora CF'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''05f6095b-d7f4-5485-b1e6-5afb4f0325da'', N''international'', N''club'', N''Écija Balompié'', N''Spain'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1fe933a4-220b-5f91-9179-7e1e99d72e8e'', N''international'', N''national_team'', N''Sri Lanka'', N''Sri Lanka'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''037a91d2-2c84-5397-ae38-3dda71faf5c4'', N''international'', N''national_team'', N''Sudan'', N''Sudan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8ecf7518-b2cf-5bf3-98e8-f9ee474534a6'', N''international'', N''national_team'', N''Suriname'', N''Suriname'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6e9b5a52-befa-586c-b73b-dcff9c441c38'', N''international'', N''club'', N''SV Robinhood'', N''Suriname'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf17ea94-1054-556c-9eb5-efb11b211a19'', N''international'', N''club'', N''AFC Eskilstuna'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3803b2e1-d64a-529a-8c9d-dcba7a809650'', N''international'', N''club'', N''AIK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1e18c029-7efa-58c7-98fb-b2f288bbba3d'', N''international'', N''club'', N''Akropolis IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6541976d-d064-54f3-bdea-2c69e189b712'', N''international'', N''club'', N''Ariana FC'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''74192c8f-0271-5963-af7e-8737496d0bc2'', N''international'', N''club'', N''BK Häcken'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5e1aa2b5-d3d6-5dd1-8cb5-e2e28aff15e7'', N''international'', N''club'', N''BK Olympic'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9e37e125-c4a2-5584-89b8-1dd54038f527'', N''international'', N''club'', N''Dalkurd FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f31e1cdc-ee0e-5c8e-9f8f-b2c06ef7dc77'', N''international'', N''club'', N''Degerfors IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9510b40d-94eb-5fd6-adc2-ed0e26571df9'', N''international'', N''club'', N''Djurgårdens IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ebaa58f7-b3ba-5a20-8a83-343adc730c1d'', N''international'', N''club'', N''Eskilsminne IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6ca58625-0d33-5bae-8951-9d841b4abb95'', N''international'', N''club'', N''Falkenbergs FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''27a31379-3202-565e-8fc1-0d3c17d68b08'', N''international'', N''club'', N''FBK Karlstad'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c20904c5-68f6-5038-83d6-0e40bbed7deb'', N''international'', N''club'', N''FC Stockholm Inter'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''72e6840e-9678-553f-b034-f88168a6ead1'', N''international'', N''club'', N''FC Trollhättan'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''65c323ac-5820-5328-9123-718b61d95947'', N''international'', N''club'', N''GAIS'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''68ee3a89-59eb-5bc7-8803-c69e827b53dd'', N''international'', N''club'', N''Gefle IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''659db5d4-f2cc-54d4-9b7f-474f25562192'', N''international'', N''club'', N''GIF Sundsvall'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d624060-e640-57ae-9007-c065ce4ed4b2'', N''international'', N''club'', N''Halmstads BK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''570d83ab-90b1-5345-a78c-bf93fdd347b7'', N''international'', N''club'', N''Hammarby IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6b6166e2-a141-59b1-aa36-e3dbab8490bb'', N''international'', N''club'', N''Hammarby Talang FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''844263e6-696e-5f37-9b04-36a2847f550c'', N''international'', N''club'', N''Helsingborgs IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''953965f1-08e6-5ba6-90eb-25f6d6d38638'', N''international'', N''club'', N''Husqvarna FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fb299092-5adf-5c37-88f9-15d212ceedb6'', N''international'', N''club'', N''IF Brommapojkarna'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2c0ddc4-959f-57c0-8968-8adafacbfcd7'', N''international'', N''club'', N''IF Elfsborg'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7f4b947-7ca0-5e20-93f1-c8cec35ad2ce'', N''international'', N''club'', N''IF Karlstad Fotbol'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1a7dff0f-a6ff-530f-978c-45588d1d7fbf'', N''international'', N''club'', N''IFK Göteborg'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ddd23388-a7a3-588e-8fe7-8b6927f7c18a'', N''international'', N''club'', N''IFK Malmö'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d35faaac-2271-5f09-b94d-93547f675dc3'', N''international'', N''club'', N''IFK Norrköping'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bc3e87a0-e060-5cbc-b383-e9f4c8d0fa25'', N''international'', N''club'', N''IFK Stocksund'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f8223a13-10a9-576a-b5f8-e1fb3d2bd205'', N''international'', N''club'', N''IFK Värnamo'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d46e2f03-ea4f-582b-8f6a-f228ff3f036b'', N''international'', N''club'', N''IK Brage'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96d3a045-3706-5ba9-84cd-4ad56bd1d97d'', N''international'', N''club'', N''IK Frej'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16ef6ac1-4124-5656-87e5-f9127d26d79d'', N''international'', N''club'', N''IK Oddevold'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f6a940de-5dbc-5db4-be92-d5fc08e17a19'', N''international'', N''club'', N''IK Sirius'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3a6f89f6-3e70-5331-a538-40d8d4c62b52'', N''international'', N''club'', N''Jönköpings Södra IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f43e32d2-6ac0-5513-9625-e89567042687'', N''international'', N''club'', N''Kalmar FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e8e20922-a5ae-545a-9090-2355f5254a6a'', N''international'', N''club'', N''Landskrona BoIS'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ddddfa20-e452-579f-9e38-fc73f5ab300a'', N''international'', N''club'', N''Ljungskile SK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''18d4dfce-7939-5bf1-b6d5-211f3b691714'', N''international'', N''club'', N''Lunds BK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f1c53876-e572-5246-b01b-7bafa2efa772'', N''international'', N''club'', N''Malmö FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''532777b2-5290-5d55-972f-b4af8ce508f4'', N''international'', N''club'', N''Mjällby AIF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80d39eda-8b95-5848-8d40-bc0871e60f8c'', N''international'', N''club'', N''Nordic United FC'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9dc058fc-5977-5b78-9512-37b4cefebc42'', N''international'', N''club'', N''Norrby IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e422ce47-494f-5c95-a28c-dba7419303d1'', N''international'', N''club'', N''Nyköping BIS'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''504aad77-aa02-59e8-a6d9-a0f187945c15'', N''international'', N''club'', N''Onsala BK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8b0c2e9-5b9d-5a15-8553-de90ff8e1c3c'', N''international'', N''club'', N''Oskarshamns AIK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9c250a6d-c2ca-5323-bcee-cf9f2c1ce846'', N''international'', N''club'', N''Piteå IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d8297367-aed5-5616-8c73-3cd0ccc3c9a1'', N''international'', N''club'', N''Qviding FIF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96a27f01-954f-5f8e-876b-490bd033b30f'', N''international'', N''club'', N''Sandvikens IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66bf1ecf-6d27-5506-9bff-109abbe8d73d'', N''international'', N''club'', N''Skövde AIK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''96327ea7-2940-5d4b-83b8-5263b4468e4a'', N''international'', N''club'', N''Sollentuna FK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7bd47a03-03fd-5bc0-986d-6bff3eb5d297'', N''international'', N''national_team'', N''Sweden'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8bbed01e-9ae2-5122-b217-553164c92291'', N''international'', N''club'', N''Syrianska FC'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1123d680-bcb2-5f16-bb01-5d3102c2acc1'', N''international'', N''club'', N''Torslanda IK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''163c6e9d-f00b-55d8-a313-8dea50267449'', N''international'', N''club'', N''Trelleborgs FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''2501cf2e-9200-5f8f-8cd8-4ac55d54155f'', N''international'', N''club'', N''Tvååkers IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8f0117c-742e-5c2b-9b30-be2a3cac796b'', N''international'', N''club'', N''Täby FK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e494f67c-65c5-5561-8b73-c5f09650965a'', N''international'', N''club'', N''Umeå FC'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9e94e60b-ac0d-5327-a956-87cf9a6dd9d0'', N''international'', N''club'', N''Utsiktens BK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fdce67ec-5a9c-5863-b7ec-07e3ee65244e'', N''international'', N''club'', N''Varbergs BoIS'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7df28678-f71d-58cf-aed8-b6706e1e0df3'', N''international'', N''club'', N''Vasalunds IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c361bdd6-b5bf-5f86-8f19-5ffc8abcea25'', N''international'', N''club'', N''Västerås SK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''202c91c7-508b-51e7-ba1c-fe6bbaba46f0'', N''international'', N''club'', N''Ängelholms FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''09b7b891-cd2f-52df-be1e-add9211564e2'', N''international'', N''club'', N''Åtvidabergs FF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b1426a8-7290-5dd1-93b2-dc8d70dd1ffd'', N''international'', N''club'', N''Örebro SK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''39b8831c-a818-5716-a32c-cfe9aa50d060'', N''international'', N''club'', N''Örebro Syrianska IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6c04539e-9eba-5177-893a-cf2a65fd2d3e'', N''international'', N''club'', N''Örgryte Göteborg'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aeb85b43-5f89-5407-a59c-eac7a46f5265'', N''international'', N''club'', N''Östers IF'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca342e44-6963-5b9e-9913-07492ffd593e'', N''international'', N''club'', N''Östersunds FK'', N''Sweden'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''73e62799-77a8-5d0d-92d6-3e7861ca1ba3'', N''international'', N''club'', N''AC Bellinzona'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9d912d31-1112-5520-beb5-c5d84fdf753d'', N''international'', N''club'', N''BSC Young Boys'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a60fa453-ae21-5b0f-86fc-d18e1777c550'', N''international'', N''club'', N''Concordia Basel'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2d048d67-41da-570f-8d1a-3ce13a6418b9'', N''international'', N''club'', N''FC Aarau'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c3e37ead-65ba-5aa9-92e7-31793a2e1b63'', N''international'', N''club'', N''FC Baden'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''65b33eb1-0a5b-5fe1-8e9d-2cf11beaed5e'', N''international'', N''club'', N''FC Basel'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''afb1bd69-1d73-58ee-9219-f0c072ddedc8'', N''international'', N''club'', N''FC Biel-Bienne'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fad8376d-70cf-5862-be06-1f53ac122fbe'', N''international'', N''club'', N''FC Black Stars Basel'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''657db715-63e7-5c3e-aaa0-3c0c4bb89d56'', N''international'', N''club'', N''FC Chiasso'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7c47f795-3c71-55b5-8587-baa1cd7b8ff2'', N''international'', N''club'', N''FC Dardania Lausanne'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dbbe9849-5940-56de-bf3e-f012e603f5bd'', N''international'', N''club'', N''FC Kickers Luzern'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c299b8f6-454c-534e-ab40-3e02132ae84c'', N''international'', N''club'', N''FC La Chaux-de-Fonds'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a16057ed-4fc0-5f84-adab-2c6947de9d94'', N''international'', N''club'', N''FC Lausanne'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c3d1e45b-9461-5eda-98e6-a92d626f95d7'', N''international'', N''club'', N''FC Le Mont'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''40a59026-8bb9-5fe0-b77b-b99e9128d731'', N''international'', N''club'', N''FC Locarno'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''265b2feb-0760-5e02-89ed-a8e35a5f9485'', N''international'', N''club'', N''FC Lugano'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d7651e10-301e-5501-87e3-009fceacedcf'', N''international'', N''club'', N''FC Luzern'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2f5f951d-7b26-5c50-9efa-a53580217918'', N''international'', N''club'', N''FC Red Star Zürich'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''93a46a4c-0f85-53bc-b996-cdd219582c5a'', N''international'', N''club'', N''FC Schaffhausen'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''51b1fb9b-1a0e-5b68-b6ad-bec711301a8d'', N''international'', N''club'', N''FC Sion'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b740d8e1-7b58-5ac4-be46-4d7c8cf6b6bf'', N''international'', N''club'', N''FC Solothurn'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''565b9daf-4ce0-508f-a9ee-19494308b384'', N''international'', N''club'', N''FC St. Gallen'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''930e0f41-6c65-5070-a8bf-28ecba7e570d'', N''international'', N''club'', N''FC Stade Nyonnais'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9ae8a7e2-51a7-518d-8bfb-01a385d7e426'', N''international'', N''club'', N''FC Thun'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d7ddf1e2-0bf1-56ea-aa1a-c11c3baba6b1'', N''international'', N''club'', N''FC Wettingen'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ee63f4e7-b0de-5eec-9365-60adc8c38f81'', N''international'', N''club'', N''FC Wil'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''af78f6f3-5a7e-51c3-b099-c6d341683a96'', N''international'', N''club'', N''FC Winterthur'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7765bd7b-2e07-54a1-958d-4f80f0ab0920'', N''international'', N''club'', N''FC Wohlen'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''130505eb-2b10-514f-8091-a6b0a09ddca4'', N''international'', N''club'', N''FC Zürich'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d1f12b7a-3bea-546b-b719-d0f7c2603f0e'', N''international'', N''club'', N''Grasshoppers Zürich'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f364a320-fd24-5de8-abc9-4f9944a48d20'', N''international'', N''club'', N''Iliria Solothurn'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''71387fe5-5e69-5e4e-a042-a810a6243c40'', N''international'', N''club'', N''SC Kriens'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6ae14520-332f-5f81-a413-a250e0c937fb'', N''international'', N''club'', N''Servette FC'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8da860f0-0ec3-5fd7-8244-bfaa557342db'', N''international'', N''club'', N''SR Delémont'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1243bde6-feb5-5b44-a44f-52ffe106e575'', N''international'', N''club'', N''Stade Lausanne-Ouchy'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9da66b64-713f-58c6-a4ce-b4f941194b41'', N''international'', N''club'', N''SV Schaffhausen'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d391785-3e02-5f37-9d58-16d76709f67b'', N''international'', N''national_team'', N''Switzerland'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e9ef3f6-c018-526b-85eb-7241596cc6de'', N''international'', N''club'', N''Vevey-Sports'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bf971116-d4a8-5250-b251-3eabab0d2e49'', N''international'', N''club'', N''Xamax Neuchâtel'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f1bc9f8d-a61b-57ac-a374-1b8ad515ca67'', N''international'', N''club'', N''YF Juventus Zürich'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9dfeb3a-fd4c-5b99-b2db-0b07aaa9aa86'', N''international'', N''club'', N''Yverdon-Sport FC'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c4c5e69-3803-5e55-8244-7afd088e31d5'', N''international'', N''club'', N''Zürich City'', N''Switzerland'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fb89f161-3832-5f76-a6eb-10ef2ed41708'', N''international'', N''national_team'', N''Syria'', N''Syria'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1984e18b-a78f-5046-895e-1b23a834bf69'', N''international'', N''national_team'', N''São Tomé and Príncipe'', N''São Tomé and Príncipe'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c95f5982-0f98-5543-ba6c-396a723f53aa'', N''international'', N''national_team'', N''Tahiti'', N''Tahiti'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7eba43a0-844c-519c-bad4-fb264fdce69d'', N''international'', N''national_team'', N''Taiwan'', N''Taiwan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f8fb6909-490b-5c7a-9870-d0eb692efb7f'', N''international'', N''national_team'', N''Tajikistan'', N''Tajikistan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''84d79f58-24c1-59cf-8d0f-0b090d78534d'', N''international'', N''national_team'', N''Tanzania'', N''Tanzania'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ba624bed-bdb8-5566-927e-dff7bb4ed6e7'', N''international'', N''national_team'', N''Thailand'', N''Thailand'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cc0b5151-a834-5115-894f-398453e05117'', N''international'', N''national_team'', N''Timor-Leste'', N''Timor-Leste'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''85ebbfa3-9bcd-5f4c-9c34-c99a42fb0082'', N''international'', N''national_team'', N''Togo'', N''Togo'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''83cd22ec-aed4-5bfa-afa9-46be2ae0f370'', N''international'', N''national_team'', N''Tonga'', N''Tonga'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b47f2d77-8097-516f-b3b1-521f51edaa49'', N''international'', N''national_team'', N''Trinidad and Tobago'', N''Trinidad and Tobago'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6ded333f-9ddf-510b-8f51-269f81621e98'', N''international'', N''club'', N''Espérance Sportive de Tunis'', N''Tunisia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''38b6298d-d608-5223-9b44-e181b98bad01'', N''international'', N''club'', N''JS Kairouanaise'', N''Tunisia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66b36f5f-c41e-57fb-a48f-77502715c74f'', N''international'', N''club'', N''Olympique de Béja'', N''Tunisia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d53ae9e5-85e1-5781-8dc5-7f9f87537ec4'', N''international'', N''national_team'', N''Tunisia'', N''Tunisia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2693ed28-e690-5b3a-9890-891231fbbab8'', N''international'', N''club'', N''US Ben Guerdane'', N''Tunisia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f8cf9b5-12d9-59f5-9caa-755127f0ddd3'', N''international'', N''club'', N''US Monastir'', N''Tunisia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3fa41d10-c68b-5346-9ac5-2b41e598e51a'', N''international'', N''club'', N''Adana Demirspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''85f35f2e-51d6-5d27-8f02-ca3f16020a45'', N''international'', N''club'', N''Adanaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''55e248d3-cf27-58ce-ba31-5afdd384e26b'', N''international'', N''club'', N''Akhisarspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c2483cc4-13f3-5c46-8969-12cfd3eae28c'', N''international'', N''club'', N''Akçaabat Sebatspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1dafb19c-42f8-5bea-9a58-6174d9d5ee07'', N''international'', N''club'', N''Alanyaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a5e0d91-1b1e-5244-944b-703a1f68c4d5'', N''international'', N''club'', N''Altay SK'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''692e7c22-f19c-50e5-a95a-7a876c1b3e31'', N''international'', N''club'', N''Altınordu'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b3954751-f671-5af4-ba2d-ab249901c17e'', N''international'', N''club'', N''Ankara Keçiörengücü'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0ae2d5c2-2071-5e97-affd-faa82a968efa'', N''international'', N''club'', N''Antalyaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f613de0e-9569-51e3-92b7-0b45ef5d5731'', N''international'', N''club'', N''Balıkesirspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e58f06af-0595-5421-9adc-b2c9c14a3bd4'', N''international'', N''club'', N''Bandırmaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''987346ca-8325-5473-a282-8fbd1026c263'', N''international'', N''club'', N''Beşiktaş İstanbul'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''91a41dca-9525-51ce-a685-e4f1ef67fadd'', N''international'', N''club'', N''Bodrum'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a26fede-bcfe-50a3-bbbb-49ca8f242758'', N''international'', N''club'', N''Boluspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7b4d317f-449d-511d-9548-02eaaf213cf9'', N''international'', N''club'', N''Bucaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''131e651a-4b03-5875-a0d9-17b7695f87c0'', N''international'', N''club'', N''Bursaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31a15e1f-543b-5041-b8e8-7793537cd9e5'', N''international'', N''club'', N''Denizlispor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de851b84-45bc-519a-a821-f216ba10adc0'', N''international'', N''club'', N''Diyarbakırspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c8728b74-29cd-511e-a922-4da1d0f89cb7'', N''international'', N''club'', N''Elazığspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''16d55a84-0bd1-59b6-8ca5-a8c83465d415'', N''international'', N''club'', N''Erzincanspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2ff566b2-4b86-5e7e-9bb8-9f22673ae45e'', N''international'', N''club'', N''Erzurumspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb2762cb-a2de-577e-a02f-2b597d97b455'', N''international'', N''club'', N''Eskişehirspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''72eff37d-d841-51c2-ba49-da557411a07d'', N''international'', N''club'', N''Eyüpspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e3f5841f-e8cd-5474-8207-ff39d47aefe3'', N''international'', N''club'', N''Fatih Karagümrük'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3e92f4a2-237c-52e2-b694-46b33e2962cb'', N''international'', N''club'', N''Fenerbahçe İstanbul'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c0c2fe7-0510-5c04-9e99-e2c5f36cac90'', N''international'', N''club'', N''Galatasaray İstanbul'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c655f367-d75e-5947-8b95-ed9b15cfba45'', N''international'', N''club'', N''Gaziantepspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''10f1a5fa-c195-5b0b-963c-5c8348d9ac7c'', N''international'', N''club'', N''Gazişehir Gaziantep FK'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0f415289-a852-569b-b761-5b6eb7085d5a'', N''international'', N''club'', N''Gençlerbirliği Ankara SK'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9a30d0fa-4644-5f8e-a7de-c4233ff568a2'', N''international'', N''club'', N''Giresunspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d6d48f62-8ba5-557b-b3d1-e3408c080225'', N''international'', N''club'', N''Göztepe İzmir'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f7b866ab-bd15-5659-bdc0-08e4ca87cba5'', N''international'', N''club'', N''Hacettepespor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1321acd6-47ac-5eae-ab3c-3ef837a23946'', N''international'', N''club'', N''Hatayspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bb4d4dc7-549c-50d1-b98a-b077528443ca'', N''international'', N''club'', N''İstanbul Başakşehir'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7deb9c13-0115-5f87-a447-c24227e99129'', N''international'', N''club'', N''İstanbulspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a2bef80a-d7d8-5acf-abdf-c1d995707b9b'', N''international'', N''club'', N''Karagümrük'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''42bb8b7d-c9d7-5bd7-8836-d96654954fb7'', N''international'', N''club'', N''Kardemir Karabükspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5075e86c-a00a-5378-b8e9-8e7feb7f7f43'', N''international'', N''club'', N''Karşıyaka SK'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31afa9c6-1bcb-553a-89c8-0f8e70a6c564'', N''international'', N''club'', N''Kasımpaşa İstanbul'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0beb0b6c-1537-59a6-abf4-47e58fc7ce41'', N''international'', N''club'', N''Kayseri Erciyesspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6309f75a-44b4-5d1c-8c3c-fa3f47a0495a'', N''international'', N''club'', N''Kayserispor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''db85e133-5e90-5d4d-a4c1-4edce93c3299'', N''international'', N''club'', N''Keçiörengücü'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d081d5bb-bd27-555a-a456-e6b4946e0232'', N''international'', N''club'', N''Kocaelispor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''acbb1786-448f-5094-b5b8-8044bceb43a1'', N''international'', N''club'', N''Konyaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''101f3761-63f4-5f96-99b6-0a0ca18738de'', N''international'', N''club'', N''Malatyaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7db95f9f-09eb-5439-81f6-d691c2a138d8'', N''international'', N''club'', N''Manisa'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c75b363f-c73f-5b60-8fd3-6477fd36231f'', N''international'', N''club'', N''Manisaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bdcff40c-3dc2-5fe9-8ff2-14732def38f9'', N''international'', N''club'', N''Menemenspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''01303e80-99a0-5306-83d4-48999d001527'', N''international'', N''club'', N''Mersin İdmanyurdu'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''af672e9a-c9cb-54ea-bbd1-b5d697881d46'', N''international'', N''club'', N''MKE Ankaragücü'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9dc7f6b2-26c5-5885-827e-dac11b6016b5'', N''international'', N''club'', N''Orduspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf257b01-7369-5ca1-9b8e-9dc409b9c181'', N''international'', N''club'', N''Osmanlıspor Ankara'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''30aea50e-ef09-5892-b4df-5502d77076ae'', N''international'', N''club'', N''Pendikspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''b675bc9d-9ac7-54bc-862e-b88f546561ba'', N''international'', N''club'', N''Petrol Ofisi SK (1954-2010)'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3b7d00ea-d2a3-5a83-b13d-df5536ab983e'', N''international'', N''club'', N''Sakaryaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5e9684d4-5a20-5096-8b9e-f21d09f131e2'', N''international'', N''club'', N''Samsunspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ee0916da-d8b3-5776-9b50-63a38fc3b1d7'', N''international'', N''club'', N''Sarıyer SK'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5519abf8-fbbf-577b-bac5-8997fbaaca22'', N''international'', N''club'', N''Siirtspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6e3a08cf-4bae-5693-815b-078402f5488d'', N''international'', N''club'', N''Sivasspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aec24732-cbbc-5fef-a7c2-eff4759f39b0'', N''international'', N''club'', N''Trabzonspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''140da230-60e1-5d33-a2f9-6aac5300aad9'', N''international'', N''club'', N''Turanspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a509008c-68bc-57b2-9f88-b5a7e2eeedcd'', N''international'', N''national_team'', N''Turkey'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f76321a1-2188-599f-b082-0ccbff867ccf'', N''international'', N''club'', N''Tuzlaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e98a5a1e-0e97-5cbd-8547-e9fd0e4d599c'', N''international'', N''club'', N''Vanspor FK'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dc49156a-fe41-585a-9eda-e6ef96b9dbf3'', N''international'', N''club'', N''Yeni Malatyaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0b435ac-7ee8-563a-83ea-7b046750b273'', N''international'', N''club'', N''Yozgatspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''202e69f7-67b8-5916-a290-f626a21bce33'', N''international'', N''club'', N''Zeytinburnuspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''66fb2859-df8f-5d35-b164-2a72906a0bdc'', N''international'', N''club'', N''Çanakkale Dardanelspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''81126df0-0480-56ff-b396-6ce4eedf9657'', N''international'', N''club'', N''Çaykur Rizespor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5835ac59-435b-5442-a12a-cfd22e0d99e6'', N''international'', N''club'', N''Çorum'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''362581d1-fd29-5439-94e7-792a3e0bbc57'', N''international'', N''club'', N''Ümraniyespor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d30ee8e3-2901-5396-9d25-aa10d57d5cf6'', N''international'', N''club'', N''Şanlıurfaspor'', N''Turkey'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e50f85d-f8d7-50d0-8497-10c3a372d4c0'', N''international'', N''national_team'', N''Turkmenistan'', N''Turkmenistan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''828f5175-b966-5777-8ea9-e6154864e4f1'', N''international'', N''national_team'', N''Turks and Caicos Islands'', N''Turks and Caicos Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''86f2405a-16e8-5ec6-aef3-23b0e842726b'', N''international'', N''national_team'', N''Uganda'', N''Uganda'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7b623e10-42c3-5b7b-8034-3f69f54cac39'', N''international'', N''club'', N''FC Arsenal Kyiv'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8c2f0c3-e6a4-56ae-b14f-fa577be124c1'', N''international'', N''club'', N''FC Dnipro'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''224961eb-dba9-57d5-bc91-393110557ce5'', N''international'', N''club'', N''FC Dynamo Kyiv'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''50eaeb9c-5f3f-5893-aab8-6aacd5e833ea'', N''international'', N''club'', N''FC Hirnyk-Sport'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b45e202f-3a88-5254-9f68-88ebd3df25a9'', N''international'', N''club'', N''FC Hoverla Uzhhorod (1946-2016)'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''67751d26-52be-52b4-ad40-c161ea4def5e'', N''international'', N''club'', N''FC Karpaty Lviv'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aedf09b2-7347-59a3-8293-2e0b6247f61a'', N''international'', N''club'', N''FC Kryvbas Kryvyi Rih'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ab97e8e4-2189-5402-ac17-7b5e7d7cde75'', N''international'', N''club'', N''FC Lviv'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2791aef0-9c4f-54e2-b754-f048a30c8f17'', N''international'', N''club'', N''FC Metalist Kharkiv'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8d07aa07-e4e6-5a17-a344-1f77ad07724a'', N''international'', N''club'', N''FC Metalurh Donetsk'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8034d1d8-749a-5636-9e90-ba7e60af83fc'', N''international'', N''club'', N''FC Metalurh Zaporizhya'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''82be6c0c-4eba-5392-bc60-ebba37d69370'', N''international'', N''club'', N''FC Mynai'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''98ce7568-c32d-5e19-995c-f813a45636d1'', N''international'', N''club'', N''FC Obolon Kyiv'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''82abc4eb-97a9-5316-94c6-16c63f33ff01'', N''international'', N''club'', N''FC Olimpik Donetsk'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b3f6036-04cc-5c6a-ad27-8ae6d7723315'', N''international'', N''club'', N''FC Rukh Lviv'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f2a570bc-b511-5587-add4-e71d46f1705c'', N''international'', N''club'', N''FC Sevastopol (2002-2014)'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''be5d59d3-9d04-5e45-80b7-a55a585b02ba'', N''international'', N''club'', N''FC Shakhtar Donetsk'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''10033d9e-2b56-5b20-b4a8-f89984c458b2'', N''international'', N''club'', N''FC Volyn Lutsk'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3cd4b7dc-b11f-5ca3-9133-30a59239e3b3'', N''international'', N''club'', N''FC Zirka Kropyvnytskyi'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7e19d8e2-e100-5eac-97b7-aba339ae7289'', N''international'', N''club'', N''FK Livyi Bereh'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''4ab5f9a4-67cc-5ae4-be96-a2902eacd620'', N''international'', N''club'', N''Inhulets Petrove'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''21aa5038-6766-579b-9b13-02c50b5489a6'', N''international'', N''club'', N''LNZ Cherkasy'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a6752dd4-c7c3-5935-a876-74bc6a207545'', N''international'', N''club'', N''NK Veres Rivne'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''09d4cb25-f33d-54b1-912f-8ec4a3cf80ed'', N''international'', N''club'', N''Polissya Zhytomyr'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dd700525-8f10-5fde-a608-22fd85bf36e2'', N''international'', N''club'', N''SC Dnipro-1'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3133c385-28e3-530d-9d49-8e60240421d3'', N''international'', N''national_team'', N''Ukraine'', N''Ukraine'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1dcec5b6-bb1a-5898-9c5a-ab8a8a7e162d'', N''international'', N''club'', N''Al Ain FC'', N''United Arab Emirates'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''df180c5a-f34c-5718-bedd-a4e4bcd361f2'', N''international'', N''club'', N''Baniyas Club'', N''United Arab Emirates'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2a87b4e6-1ace-52e6-87d8-e66fa55ac3bd'', N''international'', N''club'', N''Hatta Club'', N''United Arab Emirates'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''243a5e37-f6ee-559b-8177-4fb7287e05b1'', N''international'', N''national_team'', N''United Arab Emirates'', N''United Arab Emirates'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6e61f133-5994-5893-9036-0986fe9511e2'', N''international'', N''club'', N''Academica SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c27fe0ce-fa25-513b-a88a-6355f9dabccf'', N''international'', N''club'', N''AFC Ann Arbor'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''10d689f3-24f5-595d-adeb-c61d549524e8'', N''international'', N''club'', N''Atlanta United FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6cc934cd-3058-56e3-898b-573fec258a51'', N''international'', N''club'', N''Austin Bold FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''05173034-7555-5eb6-8d14-ac2d618181aa'', N''international'', N''club'', N''Austin FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7ebeca6e-d55c-5603-9b13-243cde044a13'', N''international'', N''club'', N''Birmingham Legion FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d6edcbd6-7964-5470-b66f-db305dc72f13'', N''international'', N''club'', N''Black Rock FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''88bcd6b7-70b3-5e92-a6cd-84de7b54f525'', N''international'', N''club'', N''Brazos Valley Cavalry FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6ff7926a-cc23-5a91-b3cc-a0417bbd891f'', N''international'', N''club'', N''Cal FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0d9ccbe8-ff01-5d83-9a00-ce7edb7f9a53'', N''international'', N''club'', N''CD Chivas USA (2005-2014)'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9cd95b6e-12fb-52c0-86e5-0bd695d1e8b6'', N''international'', N''club'', N''Charleston Battery'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c34739d0-21e8-52c5-b9ef-ad16ed6aa2e4'', N''international'', N''club'', N''Charlotte FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ef71d9d5-2855-562b-a2a6-477e3a3729a5'', N''international'', N''club'', N''Charlotte Independence'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''57480c27-81b5-520c-9dd0-6de4599da517'', N''international'', N''club'', N''Chattanooga Red Wolves'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''75f47a72-e37b-5a49-a4ad-569dafb8bd52'', N''international'', N''club'', N''Chicago Fire'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d103dc41-ca24-543a-bd6c-e1aac5e5de46'', N''international'', N''club'', N''Colorado Rapids'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4903af49-5ff1-5fa8-a8e2-b2840b1dd427'', N''international'', N''club'', N''Colorado Springs Switchbacks FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5c525855-e553-571f-8349-dbadaaee0d79'', N''international'', N''club'', N''Columbus Crew SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2004bb27-2b1d-5f14-9551-5058da0525e3'', N''international'', N''club'', N''D.C. United'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''47272336-071f-5759-9bc1-89445d999835'', N''international'', N''club'', N''Dayton Dutch Lions'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''480db7f5-a8c7-56e7-baca-5553bcf66330'', N''international'', N''club'', N''Des Moines Menace'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''193a8290-fb9f-566c-860e-737a2f283dda'', N''international'', N''club'', N''Duluth FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4fec3e69-c477-5252-93d6-95e53087eeb8'', N''international'', N''club'', N''El Farolito'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b1e043b8-456c-55fa-8984-4ddb03225d5a'', N''international'', N''club'', N''El Paso Locomotive FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''99e1deea-7eff-52f2-8ccc-8ca894eed90f'', N''international'', N''club'', N''Erie Commodores FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5a71279b-ba85-56e2-99ce-c3c66b7d7713'', N''international'', N''club'', N''FC Baltimore'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3ad0e98e-4d38-5d51-86d2-19cf94eeb1f8'', N''international'', N''club'', N''FC Cincinnati'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''14e272f0-7819-5333-84fd-be35541d5318'', N''international'', N''club'', N''FC Dallas'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12b0fcc2-1fb4-50ed-8b49-0081daafda3c'', N''international'', N''club'', N''FC Denver'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ca9f84ff-e642-5424-85e8-8ac0c19435b3'', N''international'', N''club'', N''FC Motown'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''430d9269-51a6-5c16-9647-a20c843f02f7'', N''international'', N''club'', N''FC Mulhouse Portland'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80532bad-3dad-5911-99a7-51b343103dad'', N''international'', N''club'', N''FC Tulsa'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''fc90302f-92e2-5f14-9794-77dbea1ae205'', N''international'', N''club'', N''Florida Soccer Soldiers'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4c6cda05-cdbf-5d27-a290-cffba4719d37'', N''international'', N''club'', N''Forward Madison FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''64d68f60-483a-5b77-a2eb-96614d2e30fd'', N''international'', N''club'', N''Fresno FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''19c10062-947e-5fb4-aefa-7ec579294e4d'', N''international'', N''club'', N''Golden State Force'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ec840f09-2586-5617-b224-f1d9a8372fce'', N''international'', N''club'', N''Greenville Triumph'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d10f8904-3ed2-5bd5-a48e-45981cbc4c85'', N''international'', N''club'', N''Hartford Athletic'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6e1e4d41-2e01-52f7-bf45-089a58902da1'', N''international'', N''club'', N''Houston Dynamo'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''74dcef3c-a6d7-5319-bed2-72e4ec10f6d3'', N''international'', N''club'', N''ii) New York Red Bulls II ## Montclair'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4a4ebf7c-b280-59e2-b27b-32361d6adfd8'', N''international'', N''club'', N''Indy Eleven'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8457fcd-28d3-560b-a159-a311718df66a'', N''international'', N''club'', N''Inter Miami CF'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9e6d228-1575-53b6-9059-2032a97b0d65'', N''international'', N''club'', N''LA Galaxy'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''27c53af7-f997-540e-b758-d2c3db3f4e04'', N''international'', N''club'', N''Lakeland Tropics'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e1ff1836-e551-5627-a103-07f079ba37f5'', N''international'', N''club'', N''Lansing Ignite FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''003c7c5c-025d-58eb-932c-7009eacd76bc'', N''international'', N''club'', N''Laredo Heat'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fe94f622-7882-5979-a374-763432cebe71'', N''international'', N''club'', N''Las Vegas Lights FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''430887e1-22c8-58e4-9c9c-f2e6e59c6b29'', N''international'', N''club'', N''Little Rock Rangers'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''aa7cdc5e-5adc-51b9-b989-d5baa1f663ca'', N''international'', N''club'', N''Los Angeles FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b391871e-1297-51cb-bb04-ba50c34cc9a4'', N''international'', N''club'', N''Loudoun United FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c186092-7eb9-5914-9120-f991b5cbca74'', N''international'', N''club'', N''Louisville City FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9adb5609-babe-5954-a37a-1f38d60b6646'', N''international'', N''club'', N''Memphis 901 FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d7489ea0-bca0-5cef-bd52-9c9a984ff648'', N''international'', N''club'', N''Miami FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''86a9a1d8-e9f3-5ebd-ad3d-8a3f7aa48c66'', N''international'', N''club'', N''Miami Fusion (1998-2001)'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb42bf1b-3f72-5932-8510-7ac6b976f07b'', N''international'', N''club'', N''Midland-Odessa Sockers FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d14c2a11-3f5d-531f-885e-7bce6c4f79b6'', N''international'', N''club'', N''Milwaukee Bavarian SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c234d8ee-9ef4-55f8-af45-0ccf2502d7ef'', N''international'', N''club'', N''Minnesota United FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0df997f-b6cf-59da-9f59-0dc8863518a4'', N''international'', N''club'', N''Nashville SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8a571910-8fa1-506a-8c8a-605bf8ecdadb'', N''international'', N''club'', N''New England Revolution'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b8734bc2-1132-5346-aeb6-cf11a6c4825b'', N''international'', N''club'', N''New Mexico United'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''636d92b6-2605-5fd3-ac2a-19e943761e2a'', N''international'', N''club'', N''New York City FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c7903d14-8429-5fd6-b628-2fb88ac55c25'', N''international'', N''club'', N''New York Cosmos'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ad88320f-23a3-5983-bada-d60d41bdd981'', N''international'', N''club'', N''New York Red Bulls'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9b0e3f25-25ee-56e9-a006-68da3bf42c2a'', N''international'', N''club'', N''New York Red Bulls U23'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3eb82d43-6b01-5b78-a612-e3366897bf24'', N''international'', N''club'', N''North Carolina FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''42ece3f1-3f8a-5100-b0ea-5caa04016e6b'', N''international'', N''club'', N''NTX Rayados'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fa3b860c-3d1b-57ac-848a-796e31f7281f'', N''international'', N''club'', N''OKC Energy FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b176693e-f30e-576f-b24a-0070f6b8b809'', N''international'', N''club'', N''Orange County FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''63b5ce39-c7e8-5843-8642-77aaa7c5bffe'', N''international'', N''club'', N''Orange County SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''fcbb4d5d-2f81-550e-b55f-06e92540974d'', N''international'', N''club'', N''Orlando City SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d574df83-e35a-5f14-b9ff-3589dd6b0dc4'', N''international'', N''club'', N''Philadelphia Lone Star FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3b4501bb-6570-5995-8bab-03bdbd2f9374'', N''international'', N''club'', N''Philadelphia Union'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ba8ac4c1-5f61-5c96-b54f-dd612fbbbe86'', N''international'', N''club'', N''Phoenix Rising FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f72d617f-276e-5024-a46c-dbfdc6e844f5'', N''international'', N''club'', N''Pittsburgh Riverhounds SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''22ac6d5d-7dc7-5c63-b9e3-f6fb43906ca0'', N''international'', N''club'', N''Portland Timbers'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''655cbce5-0367-53f0-bd03-8d8195001ba5'', N''international'', N''club'', N''Reading United AC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''80511ca6-bf11-55be-a1b5-c745de47ad79'', N''international'', N''club'', N''Real Monarchs'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''9bc4cbcb-280b-5918-99c3-09dc96aa06a1'', N''international'', N''club'', N''Real Salt Lake'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''03f30cbe-853b-5bfa-a02d-d010427f966d'', N''international'', N''club'', N''Reno 1868 FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''df9ba968-d301-514f-b5be-9769c9819534'', N''international'', N''club'', N''Richmond Kickers'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''87bbd527-3b69-57c8-a2a7-736a8535ca1a'', N''international'', N''club'', N''Rio Grande Valley FC Toros'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a9da245d-62df-564d-b709-9f5ad8c57b2e'', N''international'', N''club'', N''Sacramento Republic FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b99339a9-e6c6-54f6-9ac3-bf558cb6cf96'', N''international'', N''club'', N''Saint Louis City'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8d41bc6b-2ac8-5f74-93e8-e3881754c1a3'', N''international'', N''club'', N''Saint Louis FC (2014-2020)'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3a467ebf-2414-5a4c-892f-74888e469a3c'', N''international'', N''club'', N''San Antonio FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ed371d8e-97f7-5c79-81b5-09421b51e3f4'', N''international'', N''club'', N''San Diego Loyal SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''429f8a15-5b32-5e53-8282-a7d2cfb5e7a5'', N''international'', N''club'', N''San Jose Earthquakes'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''95b83b2c-8376-5bf6-8cc4-8ce30d6d5b35'', N''international'', N''club'', N''Seattle Sounders FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''28be108d-b511-5c46-9699-44f3ac5ea3ea'', N''international'', N''club'', N''South Georgia Tormenta FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c127c068-9297-52a9-8f89-e2c7293c7414'', N''international'', N''club'', N''Sporting Kansas City'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ed602c6d-588e-575e-b886-a22c28d22925'', N''international'', N''club'', N''Tacoma Defiance'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6bece4d4-7816-5194-9ea6-97346fb83613'', N''international'', N''club'', N''Tampa Bay Mutiny (1996-2001)'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''059410ea-1721-519e-a682-b2e048c6d7e6'', N''international'', N''club'', N''Tampa Bay Rowdies'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4f80f59c-b750-5bf5-85b3-74d544156980'', N''international'', N''club'', N''The Villages SC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1d72d8c3-4b9e-5bec-a1a6-f08fda5b9369'', N''international'', N''national_team'', N''United States'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''824a808b-9374-5b2e-afce-bf4d5f085f04'', N''international'', N''club'', N''Virginia United FC'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''23c455dc-dfa2-545c-bf5a-af156b8d7a54'', N''international'', N''club'', N''West Chester Predators'', N''United States'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''36c326fb-47c1-5527-816d-96c2e5787aaf'', N''international'', N''national_team'', N''United States Virgin Islands'', N''United States Virgin Islands'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3bac3e9a-ce12-5426-8486-1ce63632bba9'', N''international'', N''club'', N''Boston River'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''211818e8-d963-5106-b9db-987823ff89f6'', N''international'', N''club'', N''CA Cerro'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''602d4c50-9456-5934-a3fe-e5d8e72e7a2a'', N''international'', N''club'', N''CA Peñarol'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c855d44a-717e-5e43-abad-e1b927b05516'', N''international'', N''club'', N''CA Progreso'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''1c18a1bf-8e10-5d90-8219-78ecebc3557a'', N''international'', N''club'', N''CA Rentistas'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''33a38c46-f04e-55dc-a320-4ee5901c386c'', N''international'', N''club'', N''CA River Plate'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b228e8a0-c322-53a3-b7a0-196fa099284f'', N''international'', N''club'', N''CD Maldonado'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''20865b80-7431-5b33-9bf3-471f87decdb3'', N''international'', N''club'', N''Centro Atlético Fénix'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f99dd4b2-5145-5765-bd05-9bb414f6d17d'', N''international'', N''club'', N''Cerro Largo'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7f87ed17-4cdd-5d1c-a3b1-372720e6411c'', N''international'', N''club'', N''Club Plaza Colonia de Deportes'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''62c8b460-dec4-5338-ac56-0808b7d80ef8'', N''international'', N''club'', N''CS Miramar Misiones'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c545d6ab-2ed5-5b92-9f07-4270f37774be'', N''international'', N''club'', N''Danubio FC'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d54f2de5-6777-5b1a-8e9a-7e5a97f39bcb'', N''international'', N''club'', N''Defensor Sporting'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ff2cced3-4a38-5b60-b66b-0a850e9b4851'', N''international'', N''club'', N''El Tanque Sisley'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''b6df2362-5d9a-547f-9d69-5392a4b7cf6b'', N''international'', N''club'', N''Juventud de Las Piedras'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ccd05db7-9aed-5b84-934d-c7d01f44a3eb'', N''international'', N''club'', N''La Luz FC'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''31100751-dd97-5862-b766-e68a12177dfc'', N''international'', N''club'', N''Liverpool Montevideo'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''24b6111d-05a7-5240-a13e-8d1ef36b7525'', N''international'', N''club'', N''Montevideo City'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit));
    INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''6292de43-a7af-5423-be71-b25511d9dfba'', N''international'', N''club'', N''Montevideo Wanderers'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''ff3ed2cd-2e0e-54e6-92e2-1aae89928970'', N''international'', N''club'', N''Nacional de Montevideo'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''adc2e373-dabd-5eca-9532-320db53cdc9b'', N''international'', N''club'', N''Racing CM'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''671375c2-af35-567c-a708-07f74d0fb6e6'', N''international'', N''club'', N''Rampla Juniors'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''25c3f40e-a989-5f60-ae5c-4cbdbad4d4f0'', N''international'', N''club'', N''Sud América'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3f71d7ce-b6c1-5420-a1ce-a15255cad2ea'', N''international'', N''national_team'', N''Uruguay'', N''Uruguay'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d1051003-4f94-54c7-b806-b4e12fbf2e4b'', N''international'', N''national_team'', N''Uzbekistan'', N''Uzbekistan'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''30bf6d71-f1f7-55ed-87f2-1896437b56a3'', N''international'', N''national_team'', N''Vanuatu'', N''Vanuatu'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c83200e7-d41a-5ff3-9003-076081bbd43b'', N''international'', N''club'', N''AC Mineros'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c0400d6c-5cb8-52b6-bb16-0c11ee23a9c2'', N''international'', N''club'', N''Academia Puerto Cabello'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''12cbbba1-7820-5730-b6b9-b69be940d4e7'', N''international'', N''club'', N''Aragua FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''41e27490-0bce-5218-abf3-ac2870537a79'', N''international'', N''club'', N''Atlético El Vigía'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''90bd07c1-8a69-5cc4-9db2-1808416530bd'', N''international'', N''club'', N''Atlético Venezuela'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''dfd9f853-59e8-525a-937d-e96135d0972b'', N''international'', N''club'', N''Carabobo FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''8381e7e2-9793-57a4-8688-f3e9fc464ed0'', N''international'', N''club'', N''Caracas FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4b17ad41-3044-5043-8b5b-520453ae363b'', N''international'', N''club'', N''Deportivo Anzoátegui'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f541f2a2-8089-5aef-b310-39528db459e8'', N''international'', N''club'', N''Deportivo La Guaira'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e0f6f9a2-047d-5400-bb94-10b801946036'', N''international'', N''club'', N''Deportivo Lara'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6585d440-6b43-5fd6-8eac-72e70dc9d3d1'', N''international'', N''club'', N''Deportivo Petare'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''5643a3fe-bc53-5d88-a3e4-3d45594becb7'', N''international'', N''club'', N''Deportivo Táchira'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''3cb66b0b-6641-5e3f-9e9b-27cee192bc24'', N''international'', N''club'', N''Estudiantes de Caracas'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''0270baaa-4159-561f-92d0-4584575bef24'', N''international'', N''club'', N''Estudiantes de Mérida'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''f1941279-2dca-5a5b-b56d-bdf2289502fe'', N''international'', N''club'', N''LALA FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''924f75d8-e51a-5b55-a381-031721b33711'', N''international'', N''club'', N''Llaneros Guanare'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bbb9eefc-0848-5cf4-96ff-bc828fcb6ac1'', N''international'', N''club'', N''Metropolitanos FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''e9b811b4-1dc6-5a66-983b-fe99e1e6b071'', N''international'', N''club'', N''Monagas Sport Club'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c232aa52-986d-53d0-8fd8-ea0f89a57e35'', N''international'', N''club'', N''Portuguesa FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cf58d2ab-8c8a-5190-a979-2c52f8d0ef01'', N''international'', N''club'', N''Rayo Zuliano'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''942faa23-612c-5f16-b3c5-6ae68d594168'', N''international'', N''club'', N''Trujillanos FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''46bbce4c-682b-538c-8ec8-7062699791ed'', N''international'', N''club'', N''Tucanes FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''255de0ac-a81a-5295-9773-ad80300724ef'', N''international'', N''national_team'', N''Venezuela'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''4198fbd1-4a2a-544b-a3cc-f23f881c0d9d'', N''international'', N''club'', N''Yaracuyanos FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''7d7d1018-b7d0-5fea-8355-77c0780a2981'', N''international'', N''club'', N''Zamora FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''cb1168f4-fb33-57ba-b129-4d28c1e78ee4'', N''international'', N''club'', N''Zulia FC'', N''Venezuela'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2872b471-0ac2-5ab6-b501-a8efe4bf8d08'', N''international'', N''national_team'', N''Vietnam'', N''Vietnam'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d254080e-6dea-5f7c-9eb4-efcf6d081fbf'', N''international'', N''club'', N''Aberdare Athletic FC (1893-1928)'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''23d7dc7f-1bcf-5a55-b9ab-f41648759b69'', N''international'', N''club'', N''Afan Lido FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''78a5a81c-2686-5c59-b3c3-e392bc42c7e3'', N''international'', N''club'', N''Briton Ferry Llansawel AFC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit))');
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] OFF;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] ON;
    EXEC(N'INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
    VALUES (''e57517f3-47fc-5096-a978-75b4ecb3b166'', N''international'', N''club'', N''Caersws FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''89941a78-7027-5e8c-a4d7-0d82891733af'', N''international'', N''club'', N''Cardiff City FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''de958f03-0a32-5916-9c9c-485e158f6dc4'', N''international'', N''club'', N''Cwmbrân Town AFC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''94be36da-042d-579e-9d16-cd52976f326d'', N''international'', N''club'', N''Flint Town United FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''c15b7eed-3acd-563d-ab4d-c269f67ed945'', N''international'', N''club'', N''Haverfordwest County AFC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''2abb0752-99ae-5a37-8a4a-cea8762c929d'', N''international'', N''club'', N''Llandudno FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''6e36cb1e-ba9d-56ac-9a3d-8032d635021a'', N''international'', N''club'', N''Llanelli AFC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a255a53c-10f7-553e-9aa3-fd1783b6e5ed'', N''international'', N''club'', N''Merthyr Town FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''d48020e6-4b52-56fe-b28a-805270b68774'', N''international'', N''club'', N''Newport County AFC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''bef184a6-3d0c-5491-be1f-1bf7b4fe8411'', N''international'', N''club'', N''Porthmadog FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''059f2da9-9962-50f7-9308-50864abec0bd'', N''international'', N''club'', N''Prestatyn Town FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''be3f2da3-4b7b-595d-b981-2de39f149c0f'', N''international'', N''club'', N''Rhyl FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''709f5947-edfd-52a9-ad12-815a2b4ea158'', N''international'', N''club'', N''Swansea City AFC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''04e147b0-5faf-5549-b7b2-2595467b4008'', N''international'', N''club'', N''The New Saints FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''55498f63-7e8e-5398-8747-5a4aa36a5470'', N''international'', N''national_team'', N''Wales'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''70fc36b9-85f5-51f4-ab8c-853162fd54bb'', N''international'', N''club'', N''Welshpool Town FC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''a59e0b7b-dd24-5d07-82bf-fbccf4f4a945'', N''international'', N''club'', N''Wrexham AFC'', N''Wales'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''148f7d3c-637d-5a90-b7bb-8dbaeaa3bdd7'', N''international'', N''national_team'', N''Yemen'', N''Yemen'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''44fd7c70-b5de-57a1-b011-88a1df053ef7'', N''international'', N''national_team'', N''Zambia'', N''Zambia'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit)),
    (''414e2605-b4f6-5a10-8d99-bae15afd52dc'', N''international'', N''national_team'', N''Zimbabwe'', N''Zimbabwe'', ''2026-12-21T00:00:00.0000000Z'', NULL, NULL, NULL, CAST(0 AS bit))');
    IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'Category', N'Kind', N'Name', N'Country', N'CreatedAt', N'CreatedBy', N'UpdatedAt', N'UpdatedBy', N'IsDeleted') AND [object_id] = OBJECT_ID(N'[FootballTeams]'))
        SET IDENTITY_INSERT [FootballTeams] OFF;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221130000_RegistrationFootballTeams'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221130000_RegistrationFootballTeams', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221140000_FootballResultNotifications'
)
BEGIN
    ALTER TABLE [FootballTeams] ADD [ApiFootballTeamId] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221140000_FootballResultNotifications'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_FootballTeams_ApiFootballTeamId] ON [FootballTeams] ([ApiFootballTeamId]) WHERE [ApiFootballTeamId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221140000_FootballResultNotifications'
)
BEGIN
    ALTER TABLE [Notifications] ADD [DeduplicationKey] nvarchar(160) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221140000_FootballResultNotifications'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Notifications_UserId_DeduplicationKey] ON [Notifications] ([UserId], [DeduplicationKey]) WHERE [DeduplicationKey] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221140000_FootballResultNotifications'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221140000_FootballResultNotifications', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221150000_AddEgyptianLeagueClubs'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '4b4c8f76-19d2-5a12-8680-b6dff61b037c')
        INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
        VALUES ('4b4c8f76-19d2-5a12-8680-b6dff61b037c', 'egyptian', 'club', 'Abu Qir Fertilizers', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
    IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '7671a1dc-d203-5cc9-b7e6-62b97e24e815')
        INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
        VALUES ('7671a1dc-d203-5cc9-b7e6-62b97e24e815', 'egyptian', 'club', 'Asyut Petroleum', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
    IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '985ad48f-e821-5462-af7d-9f1e191f4200')
        INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
        VALUES ('985ad48f-e821-5462-af7d-9f1e191f4200', 'egyptian', 'club', 'Eastern Company', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
    IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = 'edf4e62a-f6c9-53af-9730-5d6dbdb3180e')
        INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
        VALUES ('edf4e62a-f6c9-53af-9730-5d6dbdb3180e', 'egyptian', 'club', 'El Qanah SC', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
    IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '92da41f8-cc51-5eba-97d3-4d39dc2a682e')
        INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
        VALUES ('92da41f8-cc51-5eba-97d3-4d39dc2a682e', 'egyptian', 'club', 'El Mansoura SC', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
    IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '9c28c8fa-a192-5839-92bc-2bc24b8b84d8')
        INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
        VALUES ('9c28c8fa-a192-5839-92bc-2bc24b8b84d8', 'egyptian', 'club', 'El Olympi', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
    IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = 'ed489110-e4ba-5de5-a902-de7e95ea66cc')
        INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
        VALUES ('ed489110-e4ba-5de5-a902-de7e95ea66cc', 'egyptian', 'club', 'Tersana SC', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221150000_AddEgyptianLeagueClubs'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221150000_AddEgyptianLeagueClubs', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221160000_StudentRegistrationDetails'
)
BEGIN
    ALTER TABLE [Users] ADD [OutsideArea] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221160000_StudentRegistrationDetails'
)
BEGIN
    ALTER TABLE [Users] ADD [RegistrationNotes] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221160000_StudentRegistrationDetails'
)
BEGIN
    ALTER TABLE [Users] ADD [WhatsAppPhone] nvarchar(32) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221160000_StudentRegistrationDetails'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221160000_StudentRegistrationDetails', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    ALTER TABLE [Users] ADD [ServiceClass] nvarchar(160) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    ALTER TABLE [Users] ADD [ServiceClassYear] nvarchar(80) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    ALTER TABLE [Users] ADD [AddressBuilding] nvarchar(80) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    ALTER TABLE [Users] ADD [AddressStreet] nvarchar(160) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    ALTER TABLE [Users] ADD [AddressBranchesFrom] nvarchar(250) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    ALTER TABLE [Users] ADD [AddressLandmark] nvarchar(250) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    ALTER TABLE [Users] ADD [AddressFloor] nvarchar(40) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    ALTER TABLE [Users] ADD [AddressApartment] nvarchar(40) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221170000_NonStudentRegistrationData'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221170000_NonStudentRegistrationData', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    ALTER TABLE [Users] ADD [RegistrationRejectionReason] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    ALTER TABLE [Users] ADD [RegistrationReviewedBy] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    ALTER TABLE [Users] ADD [RegistrationReviewedAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    CREATE TABLE [StageAssignments] (
        [Id] uniqueidentifier NOT NULL,
        [StageId] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [From] datetime2 NOT NULL,
        [To] datetime2 NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_StageAssignments] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_StageAssignments_Stages_StageId] FOREIGN KEY ([StageId]) REFERENCES [Stages] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_StageAssignments_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    CREATE INDEX [IX_StageAssignments_StageId_UserId] ON [StageAssignments] ([StageId], [UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    CREATE INDEX [IX_StageAssignments_UserId] ON [StageAssignments] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_FamilyMembers_FamilyId] ON [FamilyMembers] ([FamilyId]) WHERE [RoleInFamily] = ''secretary'' AND [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_PointsTransactions_SourceId] ON [PointsTransactions] ([SourceId]) WHERE [SourceType] = ''registration_bonus'' AND [SourceId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261222100000_HierarchicalStudentApprovals'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261222100000_HierarchicalStudentApprovals', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223100000_StudentAvatarApproval'
)
BEGIN
    ALTER TABLE [Users] ADD [PendingAvatar] nvarchar(500) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223100000_StudentAvatarApproval'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223100000_StudentAvatarApproval', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223104326_AddUserConsents'
)
BEGIN
    CREATE TABLE [UserConsents] (
        [Id] uniqueidentifier NOT NULL,
        [UserId] uniqueidentifier NOT NULL,
        [DocumentKey] nvarchar(40) NOT NULL,
        [Version] nvarchar(32) NOT NULL,
        [AcceptedAt] datetime2 NOT NULL,
        [Source] nvarchar(24) NOT NULL,
        [GuardianName] nvarchar(200) NULL,
        [GuardianPhone] nvarchar(32) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_UserConsents] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_UserConsents_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223104326_AddUserConsents'
)
BEGIN
    CREATE INDEX [IX_UserConsents_DocumentKey_Version] ON [UserConsents] ([DocumentKey], [Version]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223104326_AddUserConsents'
)
BEGIN
    CREATE INDEX [IX_UserConsents_UserId_DocumentKey_Version] ON [UserConsents] ([UserId], [DocumentKey], [Version]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223104326_AddUserConsents'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223104326_AddUserConsents', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223110000_DropFamilyMemberSecretaryIndex'
)
BEGIN
    DROP INDEX [IX_FamilyMembers_FamilyId] ON [FamilyMembers];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223110000_DropFamilyMemberSecretaryIndex'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223110000_DropFamilyMemberSecretaryIndex', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223120000_LegacyNationalTeamCleanup'
)
BEGIN
    UPDATE [FootballTeams] SET [IsDeleted] = 1 WHERE [Kind] = N'national_team' AND [IsDeleted] = 0 AND [Id] <> 'F6A2827F-0386-5B53-8077-F15E234FAC87';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223120000_LegacyNationalTeamCleanup'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223120000_LegacyNationalTeamCleanup', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223130000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_PointsTransactions_StudentId] ON [PointsTransactions];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223130000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_PointsTransactions_FamilyId_CreatedAt] ON [PointsTransactions] ([FamilyId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223130000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_PointsTransactions_StudentId_CreatedAt] ON [PointsTransactions] ([StudentId], [CreatedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223130000_PerformanceIndexes'
)
BEGIN
    EXEC(N'CREATE INDEX [IX_Notifications_UserId_CreatedAt_Unread] ON [Notifications] ([UserId], [CreatedAt]) WHERE [ReadAt] IS NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223130000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_GroupAssignments_UserId_AssignmentRole_To] ON [GroupAssignments] ([UserId], [AssignmentRole], [To]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223130000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_FamilyMembers_FamilyId_RoleInFamily] ON [FamilyMembers] ([FamilyId], [RoleInFamily]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223130000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_AttendanceRecords_StudentId_Status] ON [AttendanceRecords] ([StudentId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223130000_PerformanceIndexes'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223130000_PerformanceIndexes', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223140000_AddPushOutboxAndWorkerLease'
)
BEGIN
    CREATE TABLE [BackgroundTaskLeases] (
        [Id] uniqueidentifier NOT NULL,
        [Key] nvarchar(100) NOT NULL,
        [Owner] nvarchar(64) NOT NULL,
        [LockedUntil] datetime2 NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_BackgroundTaskLeases] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223140000_AddPushOutboxAndWorkerLease'
)
BEGIN
    CREATE TABLE [PushOutboxMessages] (
        [Id] uniqueidentifier NOT NULL,
        [NotificationId] uniqueidentifier NULL,
        [UserId] uniqueidentifier NOT NULL,
        [Title] nvarchar(200) NOT NULL,
        [TitleEn] nvarchar(200) NULL,
        [Body] nvarchar(max) NOT NULL,
        [BodyEn] nvarchar(max) NULL,
        [Link] nvarchar(300) NULL,
        [Status] nvarchar(16) NOT NULL DEFAULT N'pending',
        [Attempts] int NOT NULL,
        [NextAttemptAt] datetime2 NOT NULL,
        [LockedUntil] datetime2 NULL,
        [LockOwner] nvarchar(64) NULL,
        [ProcessedAt] datetime2 NULL,
        [LastError] nvarchar(64) NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedBy] uniqueidentifier NULL,
        [UpdatedAt] datetime2 NULL,
        [UpdatedBy] uniqueidentifier NULL,
        [IsDeleted] bit NOT NULL,
        CONSTRAINT [PK_PushOutboxMessages] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PushOutboxMessages_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223140000_AddPushOutboxAndWorkerLease'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_BackgroundTaskLeases_Key] ON [BackgroundTaskLeases] ([Key]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223140000_AddPushOutboxAndWorkerLease'
)
BEGIN
    CREATE INDEX [IX_PushOutboxMessages_Status_NextAttemptAt] ON [PushOutboxMessages] ([Status], [NextAttemptAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223140000_AddPushOutboxAndWorkerLease'
)
BEGIN
    CREATE INDEX [IX_PushOutboxMessages_UserId] ON [PushOutboxMessages] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223140000_AddPushOutboxAndWorkerLease'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223140000_AddPushOutboxAndWorkerLease', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224080134_Phase0ConcurrencyAndAudit'
)
BEGIN
    ALTER TABLE [AppSettings] ADD [RowVersion] rowversion NOT NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224080134_Phase0ConcurrencyAndAudit'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_CurrencyTransactions_RefId] ON [CurrencyTransactions] ([RefId]) WHERE [Type] = ''refund'' AND [IsDeleted] = 0 AND [RefId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224080134_Phase0ConcurrencyAndAudit'
)
BEGIN
    CREATE INDEX [IX_AuditLogs_Entity_At] ON [AuditLogs] ([Entity], [At]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261224080134_Phase0ConcurrencyAndAudit'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261224080134_Phase0ConcurrencyAndAudit', N'10.0.16');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261225051037_Phase3PointsIdempotency'
)
BEGIN
    ALTER TABLE [PointsTransactions] ADD [IdempotencyKey] nvarchar(200) NOT NULL DEFAULT N'';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261225051037_Phase3PointsIdempotency'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_PointsTransactions_IdempotencyKey] ON [PointsTransactions] ([IdempotencyKey]) WHERE [IdempotencyKey] <> ''''');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261225051037_Phase3PointsIdempotency'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261225051037_Phase3PointsIdempotency', N'10.0.16');
END;

COMMIT;
GO

