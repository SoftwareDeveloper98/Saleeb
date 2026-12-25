-- Run in SSMS against SaleebOsroty_Dev. Read-only. No national IDs or passwords returned.
-- Leave @StudentId NULL to see all active students, including missing assignments.
DECLARE @StudentId uniqueidentifier = NULL; -- Optional: paste a Users.Id GUID here.
DECLARE @Now datetime2 = SYSUTCDATETIME();

;WITH CurrentAssignments AS
(
    SELECT UserId, GroupId, AssignmentRole, ServantId
    FROM dbo.GroupAssignments
    WHERE IsDeleted = 0 AND [From] <= @Now AND ([To] IS NULL OR [To] > @Now)
),
ClassServants AS
(
    SELECT DISTINCT ca.GroupId, u.Id AS ServantUserId, u.FullName AS ServantName
    FROM CurrentAssignments ca
    JOIN dbo.Users u ON u.Id = ca.UserId
    WHERE ca.AssignmentRole = 'servant' AND u.Role = 'servant'
      AND u.Status = 'active' AND u.IsDeleted = 0
)
SELECT s.FullName AS StudentName, g.Name AS ClassName, cs.ServantName,
       CASE WHEN sa.GroupId IS NULL THEN 'No current class'
            WHEN g.Id IS NULL THEN 'Class missing or deleted'
            WHEN cs.ServantUserId IS NULL THEN 'No active class servant'
            WHEN NOT EXISTS (SELECT 1 FROM dbo.FamilyMembers fm
                             WHERE fm.UserId = cs.ServantUserId AND fm.FamilyId = g.FamilyId
                               AND fm.IsDeleted = 0) THEN 'Check servant family membership'
            ELSE 'Shared class' END AS ClassLink,
       CASE WHEN sa.ServantId = cs.ServantUserId THEN 1 ELSE 0 END AS IsPrimaryServant,
       latest.Status AS LastRequestStatus, latest.CreatedAt AS RequestedUtc,
       latest.IdentifierType, latest.ExpiresAt AS ExpiresUtc,
       latest.Id AS RequestId, s.Id AS StudentId, sa.GroupId, cs.ServantUserId,
       g.FamilyId AS ClassFamilyId, latest.FamilyId AS RequestFamilyId
FROM dbo.Users s
LEFT JOIN CurrentAssignments sa ON sa.UserId = s.Id AND sa.AssignmentRole = 'student'
LEFT JOIN dbo.Groups g ON g.Id = sa.GroupId AND g.IsDeleted = 0
LEFT JOIN ClassServants cs ON cs.GroupId = g.Id
OUTER APPLY (
    SELECT TOP (1) r.Id, r.Status, r.CreatedAt, r.IdentifierType, r.ExpiresAt, r.FamilyId
    FROM dbo.PasswordResetRequests r
    WHERE r.TargetUserId = s.Id AND r.IsDeleted = 0
    ORDER BY r.CreatedAt DESC, r.Id DESC
) latest
WHERE s.Role = 'student' AND s.Status = 'active' AND s.IsDeleted = 0
  AND (@StudentId IS NULL OR s.Id = @StudentId)
ORDER BY s.FullName, g.Name, cs.ServantName;

-- Class membership is only one part of access. Test the effective permissions
-- through GET /api/v1/password-resets?status=pending using each servant account.
-- To see the event trail, use RequestId from the first result.
DECLARE @RequestId uniqueidentifier = NULL;
IF @RequestId IS NOT NULL
    SELECT [At], [Action], ActorId
    FROM dbo.PasswordResetEvents
    WHERE RequestId = @RequestId AND IsDeleted = 0
    ORDER BY [At];
