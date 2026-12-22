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

