-- =============================================
-- Digital Signature System - Database Script
-- Run this in SQL Server Management Studio
-- =============================================

USE master;
GO

-- Create Database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'DigitalSignatureDB')
BEGIN
    CREATE DATABASE DigitalSignatureDB;
END
GO

USE DigitalSignatureDB;
GO

-- =============================================
-- Table: PDFDocuments
-- Stores uploaded PDF info
-- =============================================
IF OBJECT_ID('dbo.PDFDocuments', 'U') IS NOT NULL
    DROP TABLE dbo.PDFDocuments;
GO

CREATE TABLE dbo.PDFDocuments
(
    DocumentID      INT IDENTITY(1,1) PRIMARY KEY,
    PDFName         NVARCHAR(500)   NOT NULL,
    FilePath        NVARCHAR(1000)  NOT NULL,
    TotalPages      INT             NOT NULL DEFAULT 0,
    UploadedOn      DATETIME        NOT NULL DEFAULT GETDATE(),
    IsConfirmed     BIT             NOT NULL DEFAULT 0,
    ConfirmedOn     DATETIME        NULL
);
GO

-- =============================================
-- Table: SignatureDetails
-- Stores each signature placement
-- =============================================
IF OBJECT_ID('dbo.SignatureDetails', 'U') IS NOT NULL
    DROP TABLE dbo.SignatureDetails;
GO

CREATE TABLE dbo.SignatureDetails
(
    SignatureID     INT IDENTITY(1,1) PRIMARY KEY,
    DocumentID      INT             NOT NULL,
    PDFName         NVARCHAR(500)   NOT NULL,
    PageNumber      INT             NOT NULL,
    VendorName      NVARCHAR(100)   NOT NULL,
    XPosition       DECIMAL(10,4)   NOT NULL,
    YPosition       DECIMAL(10,4)   NOT NULL,
    SignedOn        DATETIME        NOT NULL DEFAULT GETDATE(),
    IsConfirmed     BIT             NOT NULL DEFAULT 0,

    CONSTRAINT FK_Signature_Document 
        FOREIGN KEY (DocumentID) REFERENCES dbo.PDFDocuments(DocumentID)
);
GO

-- =============================================
-- Table: PageStatus
-- Tracks which pages are locked/disabled
-- =============================================
IF OBJECT_ID('dbo.PageStatus', 'U') IS NOT NULL
    DROP TABLE dbo.PageStatus;
GO

CREATE TABLE dbo.PageStatus
(
    PageStatusID    INT IDENTITY(1,1) PRIMARY KEY,
    DocumentID      INT             NOT NULL,
    PageNumber      INT             NOT NULL,
    SignatureCount  INT             NOT NULL DEFAULT 0,
    IsDisabled      BIT             NOT NULL DEFAULT 0,
    IsConfirmed     BIT             NOT NULL DEFAULT 0,

    CONSTRAINT FK_PageStatus_Document 
        FOREIGN KEY (DocumentID) REFERENCES dbo.PDFDocuments(DocumentID),
    CONSTRAINT UQ_DocumentPage 
        UNIQUE (DocumentID, PageNumber)
);
GO

-- =============================================
-- Stored Procedure: SaveSignature
-- =============================================
IF OBJECT_ID('dbo.sp_SaveSignature', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_SaveSignature;
GO

CREATE PROCEDURE dbo.sp_SaveSignature
    @DocumentID     INT,
    @PDFName        NVARCHAR(500),
    @PageNumber     INT,
    @VendorName     NVARCHAR(100),
    @XPosition      DECIMAL(10,4),
    @YPosition      DECIMAL(10,4),
    @SignatureID    INT OUTPUT,
    @SignatureCount INT OUTPUT,
    @IsDisabled     BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Check if page is already disabled
    DECLARE @CurrentCount INT = 0;
    DECLARE @Disabled BIT = 0;

    SELECT @CurrentCount = SignatureCount, @Disabled = IsDisabled
    FROM dbo.PageStatus
    WHERE DocumentID = @DocumentID AND PageNumber = @PageNumber;

    IF @Disabled = 1
    BEGIN
        SET @SignatureID = -1;
        SET @SignatureCount = @CurrentCount;
        SET @IsDisabled = 1;
        RETURN;
    END

    -- Insert signature
    INSERT INTO dbo.SignatureDetails (DocumentID, PDFName, PageNumber, VendorName, XPosition, YPosition)
    VALUES (@DocumentID, @PDFName, @PageNumber, @VendorName, @XPosition, @YPosition);

    SET @SignatureID = SCOPE_IDENTITY();

    -- Update or insert PageStatus
    IF EXISTS (SELECT 1 FROM dbo.PageStatus WHERE DocumentID = @DocumentID AND PageNumber = @PageNumber)
    BEGIN
        UPDATE dbo.PageStatus
        SET SignatureCount = SignatureCount + 1,
            IsDisabled = CASE WHEN SignatureCount + 1 >= 4 THEN 1 ELSE 0 END
        WHERE DocumentID = @DocumentID AND PageNumber = @PageNumber;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.PageStatus (DocumentID, PageNumber, SignatureCount, IsDisabled)
        VALUES (@DocumentID, @PageNumber, 1, 0);
    END

    -- Return updated values
    SELECT @SignatureCount = SignatureCount, @IsDisabled = IsDisabled
    FROM dbo.PageStatus
    WHERE DocumentID = @DocumentID AND PageNumber = @PageNumber;
END
GO

-- =============================================
-- Stored Procedure: GetSignaturesForDocument
-- =============================================
IF OBJECT_ID('dbo.sp_GetSignatures', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_GetSignatures;
GO

CREATE PROCEDURE dbo.sp_GetSignatures
    @DocumentID INT
AS
BEGIN
    SELECT 
        s.SignatureID,
        s.PDFName,
        s.PageNumber,
        s.VendorName,
        s.XPosition,
        s.YPosition,
        s.SignedOn,
        s.IsConfirmed,
        ps.SignatureCount,
        ps.IsDisabled
    FROM dbo.SignatureDetails s
    LEFT JOIN dbo.PageStatus ps ON s.DocumentID = ps.DocumentID AND s.PageNumber = ps.PageNumber
    WHERE s.DocumentID = @DocumentID
    ORDER BY s.PageNumber, s.SignedOn;
END
GO

-- =============================================
-- Stored Procedure: ConfirmSignatures
-- =============================================
IF OBJECT_ID('dbo.sp_ConfirmSignatures', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_ConfirmSignatures;
GO

CREATE PROCEDURE dbo.sp_ConfirmSignatures
    @DocumentID INT
AS
BEGIN
    UPDATE dbo.SignatureDetails SET IsConfirmed = 1 WHERE DocumentID = @DocumentID;
    UPDATE dbo.PageStatus SET IsConfirmed = 1 WHERE DocumentID = @DocumentID;
    UPDATE dbo.PDFDocuments SET IsConfirmed = 1, ConfirmedOn = GETDATE() WHERE DocumentID = @DocumentID;
END
GO

-- =============================================
-- Stored Procedure: SaveDocument
-- =============================================
IF OBJECT_ID('dbo.sp_SaveDocument', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_SaveDocument;
GO

CREATE PROCEDURE dbo.sp_SaveDocument
    @PDFName        NVARCHAR(500),
    @FilePath       NVARCHAR(1000),
    @TotalPages     INT,
    @DocumentID     INT OUTPUT
AS
BEGIN
    INSERT INTO dbo.PDFDocuments (PDFName, FilePath, TotalPages)
    VALUES (@PDFName, @FilePath, @TotalPages);
    SET @DocumentID = SCOPE_IDENTITY();
END
GO

-- =============================================
-- Stored Procedure: GetPageStatus
-- =============================================
IF OBJECT_ID('dbo.sp_GetPageStatus', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_GetPageStatus;
GO

CREATE PROCEDURE dbo.sp_GetPageStatus
    @DocumentID INT,
    @PageNumber INT
AS
BEGIN
    SELECT 
        ISNULL(SignatureCount, 0) AS SignatureCount,
        ISNULL(IsDisabled, 0) AS IsDisabled,
        ISNULL(IsConfirmed, 0) AS IsConfirmed
    FROM dbo.PageStatus
    WHERE DocumentID = @DocumentID AND PageNumber = @PageNumber;

    IF @@ROWCOUNT = 0
        SELECT 0 AS SignatureCount, 0 AS IsDisabled, 0 AS IsConfirmed;
END
GO

PRINT 'Database setup complete!';
GO

-- =============================================
-- PATCH: Add SignatureMode column
-- Run this if you already ran the original script
-- =============================================
IF NOT EXISTS (
    SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME='SignatureDetails' AND COLUMN_NAME='SignatureMode'
)
BEGIN
    ALTER TABLE dbo.SignatureDetails
    ADD SignatureMode NVARCHAR(10) NOT NULL DEFAULT 'dynamic';
    PRINT 'SignatureMode column added successfully.';
END
GO

-- =============================================
-- UPDATE sp_SaveSignature to include mode
-- =============================================
ALTER PROCEDURE dbo.sp_SaveSignature
    @DocumentID     INT,
    @PDFName        NVARCHAR(500),
    @PageNumber     INT,
    @VendorName     NVARCHAR(100),
    @XPosition      DECIMAL(10,4),
    @YPosition      DECIMAL(10,4),
    @SignatureMode  NVARCHAR(10) = 'dynamic',
    @SignatureID    INT OUTPUT,
    @SignatureCount INT OUTPUT,
    @IsDisabled     BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @CurrentCount INT = 0, @Disabled BIT = 0;

    SELECT @CurrentCount = SignatureCount, @Disabled = IsDisabled
    FROM dbo.PageStatus
    WHERE DocumentID = @DocumentID AND PageNumber = @PageNumber;

    IF @Disabled = 1
    BEGIN
        SET @SignatureID = -1; SET @SignatureCount = @CurrentCount; SET @IsDisabled = 1; RETURN;
    END

    INSERT INTO dbo.SignatureDetails
        (DocumentID, PDFName, PageNumber, VendorName, XPosition, YPosition, SignatureMode)
    VALUES
        (@DocumentID, @PDFName, @PageNumber, @VendorName, @XPosition, @YPosition, @SignatureMode);

    SET @SignatureID = SCOPE_IDENTITY();

    IF EXISTS (SELECT 1 FROM dbo.PageStatus WHERE DocumentID=@DocumentID AND PageNumber=@PageNumber)
        UPDATE dbo.PageStatus
        SET SignatureCount = SignatureCount + 1,
            IsDisabled = CASE WHEN SignatureCount + 1 >= 4 THEN 1 ELSE 0 END
        WHERE DocumentID=@DocumentID AND PageNumber=@PageNumber;
    ELSE
        INSERT INTO dbo.PageStatus (DocumentID, PageNumber, SignatureCount, IsDisabled)
        VALUES (@DocumentID, @PageNumber, 1, 0);

    SELECT @SignatureCount = SignatureCount, @IsDisabled = IsDisabled
    FROM dbo.PageStatus
    WHERE DocumentID=@DocumentID AND PageNumber=@PageNumber;
END
GO

-- =============================================
-- UPDATE sp_GetSignatures to return mode
-- =============================================
ALTER PROCEDURE dbo.sp_GetSignatures
    @DocumentID INT
AS
BEGIN
    SELECT
        s.SignatureID, s.PDFName, s.PageNumber, s.VendorName,
        s.XPosition, s.YPosition, s.SignedOn, s.IsConfirmed,
        ISNULL(ps.SignatureCount,0) AS SignatureCount,
        ISNULL(ps.IsDisabled,0)    AS IsDisabled,
        ISNULL(s.SignatureMode,'dynamic') AS SignatureMode
    FROM dbo.SignatureDetails s
    LEFT JOIN dbo.PageStatus ps
           ON s.DocumentID=ps.DocumentID AND s.PageNumber=ps.PageNumber
    WHERE s.DocumentID=@DocumentID
    ORDER BY s.PageNumber, s.SignedOn;
END
GO

PRINT 'Patch applied successfully!';
GO

-- =============================================
-- PATCH 2: Add CanvasWidth, CanvasHeight, IsCopy columns
-- Pixel coordinates support karne ke liye
-- =============================================
IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='SignatureDetails' AND COLUMN_NAME='CanvasWidth')
    ALTER TABLE dbo.SignatureDetails ADD CanvasWidth  INT NOT NULL DEFAULT 0;
IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='SignatureDetails' AND COLUMN_NAME='CanvasHeight')
    ALTER TABLE dbo.SignatureDetails ADD CanvasHeight INT NOT NULL DEFAULT 0;
IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='SignatureDetails' AND COLUMN_NAME='IsCopy')
    ALTER TABLE dbo.SignatureDetails ADD IsCopy BIT NOT NULL DEFAULT 0;
-- XPosition/YPosition already exist — now they store pixels (integers) not percentages
GO

-- Update sp_SaveSignature for new columns
ALTER PROCEDURE dbo.sp_SaveSignature
    @DocumentID     INT,
    @PDFName        NVARCHAR(500),
    @PageNumber     INT,
    @VendorName     NVARCHAR(100),
    @XPosition      DECIMAL(10,4),
    @YPosition      DECIMAL(10,4),
    @SignatureMode  NVARCHAR(10) = 'dynamic',
    @CanvasWidth    INT          = 0,
    @CanvasHeight   INT          = 0,
    @IsCopy         BIT          = 0,
    @SignatureID    INT OUTPUT,
    @SignatureCount INT OUTPUT,
    @IsDisabled     BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @CurrentCount INT = 0, @Disabled BIT = 0;
    SELECT @CurrentCount = SignatureCount, @Disabled = IsDisabled
    FROM dbo.PageStatus WHERE DocumentID=@DocumentID AND PageNumber=@PageNumber;

    IF @Disabled = 1
    BEGIN
        SET @SignatureID=-1; SET @SignatureCount=@CurrentCount; SET @IsDisabled=1; RETURN;
    END

    INSERT INTO dbo.SignatureDetails
        (DocumentID, PDFName, PageNumber, VendorName, XPosition, YPosition,
         SignatureMode, CanvasWidth, CanvasHeight, IsCopy)
    VALUES
        (@DocumentID, @PDFName, @PageNumber, @VendorName, @XPosition, @YPosition,
         @SignatureMode, @CanvasWidth, @CanvasHeight, @IsCopy);

    SET @SignatureID = SCOPE_IDENTITY();

    IF EXISTS (SELECT 1 FROM dbo.PageStatus WHERE DocumentID=@DocumentID AND PageNumber=@PageNumber)
        UPDATE dbo.PageStatus
        SET SignatureCount = SignatureCount + 1,
            IsDisabled = CASE WHEN SignatureCount + 1 >= 4 THEN 1 ELSE 0 END
        WHERE DocumentID=@DocumentID AND PageNumber=@PageNumber;
    ELSE
        INSERT INTO dbo.PageStatus (DocumentID, PageNumber, SignatureCount, IsDisabled)
        VALUES (@DocumentID, @PageNumber, 1, 0);

    SELECT @SignatureCount=SignatureCount, @IsDisabled=IsDisabled
    FROM dbo.PageStatus WHERE DocumentID=@DocumentID AND PageNumber=@PageNumber;
END
GO

-- Update sp_GetSignatures to return new columns
ALTER PROCEDURE dbo.sp_GetSignatures
    @DocumentID INT
AS
BEGIN
    SELECT
        s.SignatureID, s.PDFName, s.PageNumber, s.VendorName,
        s.XPosition, s.YPosition, s.SignedOn, s.IsConfirmed,
        ISNULL(ps.SignatureCount,0) AS SignatureCount,
        ISNULL(ps.IsDisabled,0)    AS IsDisabled,
        ISNULL(s.SignatureMode,'dynamic') AS SignatureMode,
        ISNULL(s.CanvasWidth,0)    AS CanvasWidth,
        ISNULL(s.CanvasHeight,0)   AS CanvasHeight,
        ISNULL(s.IsCopy,0)         AS IsCopy
    FROM dbo.SignatureDetails s
    LEFT JOIN dbo.PageStatus ps
           ON s.DocumentID=ps.DocumentID AND s.PageNumber=ps.PageNumber
    WHERE s.DocumentID=@DocumentID
    ORDER BY s.PageNumber, s.SignedOn;
END
GO
PRINT 'Patch 2 applied!';
GO
