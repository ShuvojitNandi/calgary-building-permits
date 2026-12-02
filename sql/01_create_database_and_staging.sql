CREATE DATABASE CalgaryPermits;
GO
USE CalgaryPermits;
GO
CREATE SCHEMA stg;
GO
CREATE SCHEMA rpt;
GO
CREATE TABLE stg.BuildingPermits (
    permitnum NVARCHAR(50), statuscurrent NVARCHAR(100),
    applieddate NVARCHAR(50), issueddate NVARCHAR(50), completeddate NVARCHAR(50),
    permittype NVARCHAR(200), permittypemapped NVARCHAR(200),
    permitclass NVARCHAR(500), permitclassgroup NVARCHAR(200), permitclassmapped NVARCHAR(200),
    workclass NVARCHAR(200), workclassgroup NVARCHAR(200), workclassmapped NVARCHAR(200),
    description NVARCHAR(MAX), applicantname NVARCHAR(500), contractorname NVARCHAR(500),
    housingunits NVARCHAR(50), estprojectcost NVARCHAR(50), totalsqft NVARCHAR(50),
    communitycode NVARCHAR(50), communityname NVARCHAR(200),
    latitude NVARCHAR(50), longitude NVARCHAR(50), locationcount NVARCHAR(50)
);