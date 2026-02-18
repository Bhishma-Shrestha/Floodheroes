-- =============================================
-- Flood Heroes Database Schema
-- MySQL Database
-- =============================================

-- Create Database (Run this first)
CREATE DATABASE IF NOT EXISTS FloodHeroesDB;
USE FloodHeroesDB;

-- =============================================
-- Table: Users
-- =============================================
DROP TABLE IF EXISTS Users;

CREATE TABLE Users (
    UserID INT PRIMARY KEY AUTO_INCREMENT,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Email VARCHAR(100) UNIQUE NOT NULL,
    PasswordHash VARCHAR(255) NOT NULL,
    CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    UpdatedAt DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    IsActive BOOLEAN DEFAULT TRUE,
    LastLogin DATETIME NULL
);

-- Index for faster email lookup
CREATE INDEX IX_Users_Email ON Users(Email);

-- =============================================
-- Table: ContactMessages
-- =============================================
DROP TABLE IF EXISTS ContactMessages;

CREATE TABLE ContactMessages (
    MessageID INT PRIMARY KEY AUTO_INCREMENT,
    Name VARCHAR(100) NOT NULL,
    Email VARCHAR(100) NOT NULL,
    Subject VARCHAR(200) NOT NULL,
    Message TEXT NOT NULL,
    CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    IsRead BOOLEAN DEFAULT FALSE,
    RespondedAt DATETIME NULL
);

-- Index for date filtering
CREATE INDEX IX_ContactMessages_CreatedAt ON ContactMessages(CreatedAt DESC);

-- =============================================
-- Table: FloodAlerts
-- =============================================
DROP TABLE IF EXISTS FloodAlerts;

CREATE TABLE FloodAlerts (
    AlertID INT PRIMARY KEY AUTO_INCREMENT,
    Title VARCHAR(200) NOT NULL,
    Description TEXT NOT NULL,
    Region VARCHAR(100) NOT NULL, -- Himalaya, Mid-Hills, Terai, etc.
    Severity VARCHAR(20) NOT NULL CHECK (Severity IN ('Low', 'Medium', 'High', 'Critical')),
    AlertType VARCHAR(50) NOT NULL, -- Warning, Advisory, Watch, Emergency
    IsActive BOOLEAN DEFAULT TRUE,
    StartDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    EndDate DATETIME NULL,
    CreatedBy INT NULL,
    CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    UpdatedAt DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (CreatedBy) REFERENCES Users(UserID)
);

-- Indexes for filtering
CREATE INDEX IX_FloodAlerts_Region ON FloodAlerts(Region);
CREATE INDEX IX_FloodAlerts_Severity ON FloodAlerts(Severity);
CREATE INDEX IX_FloodAlerts_IsActive ON FloodAlerts(IsActive);

-- =============================================
-- Table: BlogPosts
-- =============================================
DROP TABLE IF EXISTS BlogPosts;

CREATE TABLE BlogPosts (
    PostID INT PRIMARY KEY AUTO_INCREMENT,
    Title VARCHAR(200) NOT NULL,
    Slug VARCHAR(250) UNIQUE NOT NULL,
    Content TEXT NOT NULL,
    Excerpt VARCHAR(500),
    FeaturedImage VARCHAR(500),
    AuthorID INT NULL,
    Category VARCHAR(50), -- Safety, Preparedness, News, etc.
    Tags VARCHAR(500), -- Comma-separated tags
    ViewCount INT DEFAULT 0,
    IsPublished BOOLEAN DEFAULT FALSE,
    PublishedAt DATETIME NULL,
    CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    UpdatedAt DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (AuthorID) REFERENCES Users(UserID)
);

-- Indexes
CREATE INDEX IX_BlogPosts_Slug ON BlogPosts(Slug);
CREATE INDEX IX_BlogPosts_IsPublished ON BlogPosts(IsPublished);
CREATE INDEX IX_BlogPosts_PublishedAt ON BlogPosts(PublishedAt DESC);

-- =============================================
-- Table: WeatherData
-- =============================================
DROP TABLE IF EXISTS WeatherData;

CREATE TABLE WeatherData (
    WeatherID INT PRIMARY KEY AUTO_INCREMENT,
    Region VARCHAR(100) NOT NULL,
    Temperature DECIMAL(5,2),
    Humidity DECIMAL(5,2),
    Rainfall DECIMAL(7,2), -- in mm
    WindSpeed DECIMAL(5,2),
    WaterLevel DECIMAL(7,2), -- River water level in meters
    ForecastDate DATE NOT NULL,
    RecordedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    Source VARCHAR(100) -- API or Manual entry
);

-- Index for date and region queries
CREATE INDEX IX_WeatherData_ForecastDate ON WeatherData(ForecastDate DESC);
CREATE INDEX IX_WeatherData_Region ON WeatherData(Region);

-- =============================================
-- Table: EmergencyContacts
-- =============================================
DROP TABLE IF EXISTS EmergencyContacts;

CREATE TABLE EmergencyContacts (
    ContactID INT PRIMARY KEY AUTO_INCREMENT,
    OrganizationName VARCHAR(200) NOT NULL,
    ContactType VARCHAR(50) NOT NULL, -- Police, Hospital, Rescue, etc.
    PhoneNumber VARCHAR(20) NOT NULL,
    Email VARCHAR(100),
    Address VARCHAR(300),
    Region VARCHAR(100),
    IsActive BOOLEAN DEFAULT TRUE,
    CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- Insert Sample Data
-- =============================================

-- Sample Emergency Contacts
INSERT INTO EmergencyContacts (OrganizationName, ContactType, PhoneNumber, Email, Region) VALUES
('Nepal Police', 'Police', '100', 'info@police.gov.np', 'National'),
('Ambulance Service', 'Medical', '102', 'emergency@health.gov.np', 'National'),
('Fire Brigade', 'Fire', '101', 'fire@brigade.gov.np', 'National'),
('Nepal Red Cross', 'Rescue', '1130', 'info@nrcs.org', 'National'),
('Kathmandu Flood Control', 'Flood Rescue', '+977-1-4200000', 'flood@ktm.gov.np', 'Kathmandu Valley');

-- Sample Flood Alerts (example data)
INSERT INTO FloodAlerts (Title, Description, Region, Severity, AlertType, IsActive) VALUES
('Heavy Monsoon Warning', 'Heavy rainfall expected in next 48 hours. Stay alert and avoid river areas.', 'Kathmandu Valley', 'High', 'Warning', TRUE),
('River Water Level Rising', 'Bagmati River showing increased water levels. Residents near riverbanks should remain cautious.', 'Kathmandu', 'Medium', 'Advisory', TRUE),
('Terai Flood Watch', 'Continuous monitoring of water levels in Terai region due to upstream rainfall.', 'Terai', 'Medium', 'Watch', TRUE);

SELECT '✅ Database schema created successfully!' as Status;
SELECT '📊 Tables created: Users, ContactMessages, FloodAlerts, BlogPosts, WeatherData, EmergencyContacts' as Info;
SELECT '📝 Sample data inserted' as Info;
