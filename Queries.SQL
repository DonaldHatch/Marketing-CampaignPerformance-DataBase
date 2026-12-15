-- =====================================================================
-- Marketing Campaign Performance Database: Queries
-- Run these AFTER the tables have been created and the sample data loaded.
--
-- Each query starts with the business question it answers, then explains
-- what each part of the SQL does.
--
-- Table aliases used throughout:
--   m_camp   = MarketingCampaign
--   c_brand  = ClientBrand
--   camp_p   = CampaignPerformance
--   channel  = MarketingChannel
--   source   = DataSource
-- =====================================================================


-- =====================================================================
-- QUERY 1: Low-budget campaigns that still reached a large audience
-- Business question: Which campaigns with a budget under $400,000
--                    delivered more than 1,000,000 total impressions?
-- Skills shown: multi-table JOIN, SUM, GROUP BY, HAVING, ORDER BY
-- =====================================================================
SELECT
    m_camp.CampaignName,
    c_brand.BrandName,
    m_camp.Budget,
    m_camp.EndDate,
    -- Add up impressions across ALL performance rows for the campaign
    -- (a campaign can have several rows, one per channel or report).
    SUM(camp_p.Impressions) AS TotalImpressions
FROM MarketingCampaign m_camp
-- Match each campaign to its brand using the shared Brand_ID.
JOIN ClientBrand c_brand
    ON m_camp.Brand_ID = c_brand.Brand_ID
-- Match each campaign to its performance rows using the shared Campaign_ID.
-- Campaigns with no performance rows are left out by this inner join.
JOIN CampaignPerformance camp_p
    ON m_camp.Campaign_ID = camp_p.Campaign_ID
-- WHERE filters individual campaigns BEFORE the totals are calculated.
WHERE m_camp.Budget < 400000
-- Every column in SELECT that is not inside SUM() must be listed here,
-- so each campaign gets one summarized row.
GROUP BY
    m_camp.CampaignName,
    c_brand.BrandName,
    m_camp.Budget,
    m_camp.EndDate
-- HAVING filters AFTER the totals are calculated (WHERE cannot do this).
HAVING SUM(camp_p.Impressions) > 1000000
-- Show the most recently ended campaigns first.
ORDER BY m_camp.EndDate DESC;


-- =====================================================================
-- QUERY 2: Campaigns that went over budget
-- Business question: Which campaigns spent more than their approved
--                    budget, and by how much?
-- Skills shown: JOIN, SUM, GROUP BY, HAVING, calculated columns
-- =====================================================================
SELECT
    m_camp.CampaignName,
    m_camp.Budget,
    -- Total spend = the sum of Spend across all of the campaign's performance rows.
    SUM(camp_p.Spend) AS Total_Spend,
    -- Overage = total spend minus the approved budget.
    SUM(camp_p.Spend) - m_camp.Budget AS Amount_Over_Budget
FROM MarketingCampaign m_camp
-- Match each campaign to its performance rows where the Campaign_IDs are equal.
JOIN CampaignPerformance camp_p
    ON camp_p.Campaign_ID = m_camp.Campaign_ID
-- One summarized row per campaign. Name and Budget are included because
-- they appear in SELECT outside of an aggregate function.
GROUP BY m_camp.Campaign_ID, m_camp.CampaignName, m_camp.Budget
-- Keep only campaigns whose total spend is greater than their budget.
HAVING SUM(camp_p.Spend) > m_camp.Budget
-- Biggest overspend first.
ORDER BY Amount_Over_Budget DESC;


-- =====================================================================
-- QUERY 3: Digital channel efficiency
-- Business question: How well does each digital channel turn impressions
--                    into clicks, and what does a click cost?
-- Skills shown: JOIN, filtering NULLs, calculated metrics (CTR, CPC)
-- Note: TV, radio, and print have no click data (NULL), so they are
--       excluded here. Otherwise they would distort the averages.
-- =====================================================================
SELECT
    channel.ChannelName,
    channel.ChannelType,
    SUM(camp_p.Impressions) AS TotalImpressions,
    SUM(camp_p.Clicks) AS TotalClicks,
    -- Click-through rate (CTR) = clicks as a percentage of impressions.
    -- Multiplying by 100.0 (not 100) keeps the decimals.
    ROUND(SUM(camp_p.Clicks) * 100.0 / SUM(camp_p.Impressions), 2) AS ClickThroughRatePct,
    SUM(camp_p.Spend) AS TotalSpend,
    -- Cost per click (CPC) = total spend divided by total clicks.
    ROUND(SUM(camp_p.Spend) / SUM(camp_p.Clicks), 2) AS CostPerClick
FROM CampaignPerformance camp_p
-- Match each performance row to the channel it ran on.
JOIN MarketingChannel channel
    ON camp_p.Channel_ID = channel.Channel_ID
-- Only rows where clicks were actually tracked.
WHERE camp_p.Clicks IS NOT NULL
GROUP BY channel.ChannelName, channel.ChannelType
-- Best-performing channels (highest CTR) first.
ORDER BY ClickThroughRatePct DESC;


-- =====================================================================
-- QUERY 4: Campaigns with no performance data yet
-- Business question: Which campaigns have no performance results loaded?
-- Skills shown: LEFT JOIN and finding unmatched rows with IS NULL
-- Why LEFT JOIN: an INNER JOIN (like Queries 1 and 2) drops campaigns that
--                have no performance rows. A LEFT JOIN keeps every campaign.
-- =====================================================================
SELECT
    m_camp.CampaignName,
    m_camp.Status,
    m_camp.StartDate,
    m_camp.Budget
FROM MarketingCampaign m_camp
-- Keep ALL campaigns, even when no matching performance row exists.
LEFT JOIN CampaignPerformance camp_p
    ON m_camp.Campaign_ID = camp_p.Campaign_ID
-- When there is no match, every camp_p column comes back NULL.
-- Filtering on that NULL leaves only the campaigns with no results.
WHERE camp_p.Performance_ID IS NULL
ORDER BY m_camp.StartDate;


-- =====================================================================
-- QUERY 5: Spend reported through data that has not passed QA
-- Business question: How much campaign spend relies on data sources that
--                    have not passed quality assurance?
-- Skills shown: 4-table JOIN, data-quality filtering, GROUP BY
-- =====================================================================
SELECT
    source.SourceName,
    source.QualityStatus,
    m_camp.CampaignName,
    SUM(camp_p.Spend) AS SpendFromThisSource
FROM CampaignPerformance camp_p
JOIN MarketingCampaign m_camp
    ON camp_p.Campaign_ID = m_camp.Campaign_ID
JOIN DataSource source
    ON camp_p.Source_ID = source.Source_ID
-- "<>" means "not equal to". This keeps pending and failed sources only.
WHERE source.QualityStatus <> 'Passed QA'
GROUP BY source.SourceName, source.QualityStatus, m_camp.CampaignName
-- Group the results by source, then show the largest spend first.
ORDER BY source.SourceName, SpendFromThisSource DESC;


-- =====================================================================
-- QUERY 6: Rank campaigns by spend within each therapeutic area
-- Business question: Within each therapeutic area (Diabetes, Oncology, etc.),
--                    which campaigns spent the most, and how much of their
--                    budget did each one use?
-- Skills shown: CTE (WITH clause), window function (RANK), PARTITION BY
-- =====================================================================

-- Step 1: build a temporary result called campaign_totals with one row
-- per campaign and its total spend.
WITH campaign_totals AS (
    SELECT
        m_camp.Campaign_ID,
        m_camp.CampaignName,
        c_brand.TherapeuticArea,
        m_camp.Budget,
        SUM(camp_p.Spend) AS TotalSpend
    FROM MarketingCampaign m_camp
    JOIN ClientBrand c_brand
        ON m_camp.Brand_ID = c_brand.Brand_ID
    JOIN CampaignPerformance camp_p
        ON m_camp.Campaign_ID = camp_p.Campaign_ID
    GROUP BY
        m_camp.Campaign_ID,
        m_camp.CampaignName,
        c_brand.TherapeuticArea,
        m_camp.Budget
)
-- Step 2: rank those campaigns using the temporary result.
SELECT
    TherapeuticArea,
    CampaignName,
    TotalSpend,
    Budget,
    -- Percent of budget used (over 100 means over budget).
    ROUND(TotalSpend * 100.0 / Budget, 1) AS PercentOfBudgetSpent,
    -- RANK numbers the rows 1, 2, 3... by spend. PARTITION BY restarts the
    -- ranking for each therapeutic area. Ties get the same rank.
    RANK() OVER (
        PARTITION BY TherapeuticArea
        ORDER BY TotalSpend DESC
    ) AS SpendRankInArea
FROM campaign_totals
ORDER BY TherapeuticArea, SpendRankInArea;


-- =====================================================================
-- QUERY 7: Reusable campaign summary view
-- Business question: Give me one simple summary table of every campaign
--                    that I can reuse in other queries.
-- Skills shown: CREATE VIEW, LEFT JOIN, COALESCE
-- A view is a saved query. It stores no data of its own. It shows the
-- latest data from the underlying tables each time it is used.
-- =====================================================================
CREATE OR REPLACE VIEW vw_campaign_summary AS
SELECT
    m_camp.Campaign_ID,
    m_camp.CampaignName,
    c_brand.BrandName,
    c_brand.TherapeuticArea,
    m_camp.Status,
    m_camp.Budget,
    -- COALESCE replaces NULL with 0 so campaigns with no performance rows
    -- show zeros instead of blanks.
    COALESCE(SUM(camp_p.Impressions), 0) AS TotalImpressions,
    COALESCE(SUM(camp_p.Spend), 0) AS TotalSpend
FROM MarketingCampaign m_camp
JOIN ClientBrand c_brand
    ON m_camp.Brand_ID = c_brand.Brand_ID
-- LEFT JOIN so campaigns with no performance data still appear.
LEFT JOIN CampaignPerformance camp_p
    ON m_camp.Campaign_ID = camp_p.Campaign_ID
GROUP BY
    m_camp.Campaign_ID,
    m_camp.CampaignName,
    c_brand.BrandName,
    c_brand.TherapeuticArea,
    m_camp.Status,
    m_camp.Budget;

-- Using the view: active campaigns with how much budget remains.
SELECT
    CampaignName,
    BrandName,
    Budget,
    TotalSpend,
    Budget - TotalSpend AS BudgetRemaining
FROM vw_campaign_summary
WHERE Status = 'Active'
ORDER BY BudgetRemaining DESC;
