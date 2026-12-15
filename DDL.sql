Drop table MarketingCampaign cascade constraints ;
drop table CLIENTBRAND cascade constraints ;
Drop table MARKETINGCHANNEL cascade constraints;
drop table datasource cascade constraints ;
drop table campaignperformance cascade CONSTRAINTS;


create TABLE CLIENTBRAND (
  BRAND_ID       NUMBER PRIMARY KEY,
  CLIENTNAME     VARCHAR2(150) NOT NULL,
  BRANDNAME      VARCHAR2(150) NOT NULL,
  DRUGNAME       VARCHAR2(150) NOT NULL,
  THERAPEUTICAREA VARCHAR2(120),
  TARGETMARKET   VARCHAR2(120),
  ACTIVE         BOOLEAN,
  CREATEDDATE    DATE
  );
Create TABLE MarketingCampaign (
  Campaign_ID Number PRIMARY KEY,
  Brand_ID Number NOT NULL,
  CampaignName VARCHAR2(150),
  StartDate Date,
  EndDate Date,
  Budget Number(14,2),
  Objective VARCHAR2(150),
  STATUS VARCHAR2(20),
  FOREIGN KEY (BRAND_ID) REFERENCES CLIENTBRAND(BRAND_ID)
  );
Create table MarketingChannel (
  CHANNEL_ID NUMBER PRIMARY KEY,
  CHANNELNAME VARCHAR2(120) NOT NULL,
  CHANNELTYPE VARCHAR2(80),
  PUBLISHER VARCHAR2(150) NOT NULL,
  DESCRIPTION VARCHAR2(150),
  ACTIVE BOOLEAN NOT NULL,
  CREATEDDATE DATE
  );
create table DataSource (
   Source_ID Number PRIMARY KEY,
   SourceName VARCHAR2(150) NOT NULL,
   SourceType VARCHAR2(80) NOT NULL,
   Provider VARCHAR2(150) NOT NULL,
   RefreshFrequency VARCHAR2(40),
   LastUpdated TIMESTAMP,
   QualityStatus VARCHAR2(40),
   CreatedDate DATE
);
create table CampaignPerformance(
   Performance_ID NUMBER(10,0) PRIMARY Key,
   Campaign_ID NUMBER,
   Channel_ID NUMBER,
   Source_ID NUMBER,
   ReportDate Date,
   Impressions NUMBER(10,0),
   Clicks NUMBER(10,0),
   Conversions NUMBER,
   Spend NUMBER(14,2),
   FOREIGN KEY (Campaign_ID) REFERENCES MarketingCampaign (Campaign_ID),
   FOREIGN KEY (Channel_ID) REFERENCES MarketingChannel (Channel_ID),
   FOREIGN KEY (Source_ID) REFERENCES DataSource (Source_ID)
);
