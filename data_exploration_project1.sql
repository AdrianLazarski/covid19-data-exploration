/*
Covid 19 Data Exploration 

Skills used: Joins, CTE's, Temp Tables, Windows Functions, Aggregate Functions, Creating Views

*/

--Create a dedicated database for the Covid-19 data exploration project
CREATE DATABASE data_exploration_project1;
USE data_exploration_project1;

--Data loading was performed using Python scripts with Pandas and SQLAlchemy libraries

-- Calculate the percentage of deaths relative to total cases in Poland
SELECT location, date, total_cases,total_deaths, (total_deaths/total_cases)*100 AS DeathPercentage
FROM deaths
WHERE location LIKE '%Poland%'
ORDER BY 1,2
LIMIT 500;

-- Calculate the percentage of the population infected with Covid-19 in Poland
SELECT location, date, population, total_cases, (total_cases/population)*100 AS PercentPopulationInfected
FROM deaths
WHERE location LIKE '%Poland%'
ORDER BY 1,2
LIMIT 500;

-- Countries with highest infection rate relative to population
SELECT location, population, MAX(total_cases) AS HighestInfectionCount,  Max((total_cases/population))*100 AS PercentPopulationInfected
FROM deaths
GROUP BY location, population
ORDER BY PercentPopulationInfected 
DESC;

-- Countries with highest death counts relative to their populations
SELECT location, MAX(total_deaths) AS TotalDeathCount
FROM deaths
WHERE continent IS NOT NULL
GROUP BY location
ORDER BY TotalDeathCount 
DESC;

-- Contintents with the highest death counts relative to populations
SELECT continent, MAX(total_deaths) AS TotalDeathCount
FROM deaths
WHERE continent IS NOT NULL
GROUP BY continent
ORDER BY TotalDeathCount 
DESC;

-- Aggregate global new case and death counts, compute death percentage
SELECT SUM(new_cases) AS total_cases, SUM(new_deaths) AS total_deaths, SUM(new_deaths)/SUM(new_Cases)*100 AS DeathPercentage
FROM deaths
WHERE continent IS NOT NULL
ORDER BY 1,2;


--Calculate rolling total of people vaccinated and their percentage of the population using CTE and window functions
WITH PopvsVac (continent, location, date, population, New_Vaccinations, RollingPeopleVaccinated)
AS
(
    SELECT dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations, 
        SUM(vac.new_vaccinations) OVER (PARTITION BY dea.location 
        ORDER BY dea.location, dea.date) 
        AS RollingPeopleVaccinated
    FROM deaths AS dea
    JOIN vaccinations AS vac
    ON dea.date = vac.date
    AND dea.location = vac.location
    AND dea.continent = vac.continent
    WHERE dea.continent IS NOT NULL
    ORDER BY 2, 3
)
SELECT *, (RollingPeopleVaccinated/Population)*100 AS PercentageofVaccinated
FROM PopvsVac;


-- Create a temporary table to store and manipulate rolling vaccination totals
DROP TABLE IF EXISTS PercentPopulationVaccinated;

CREATE TEMPORARY TABLE PercentPopulationVaccinated (
  Continent varchar(50),
  Location varchar(100),
  Date datetime,
  Population int,
  New_vaccinations int,
  RollingPeopleVaccinated bigint
);

-- Insert rolling vaccination totals into the temporary table for further analysis
INSERT INTO PercentPopulationVaccinated
(Continent, Location, Date, Population, New_vaccinations, RollingPeopleVaccinated)
SELECT dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations, 
    SUM(vac.new_vaccinations) OVER (PARTITION BY dea.location 
    ORDER BY dea.location, dea.date) 
    AS RollingPeopleVaccinated
FROM deaths AS dea
JOIN vaccinations AS vac
ON dea.date = vac.date
AND dea.location = vac.location
AND dea.continent = vac.continent;

--Retrieve data with calculated percentage of vaccinated population from the temporary table
SELECT *, (RollingPeopleVaccinated/Population)*100 AS PercentageofVaccinated
FROM PercentPopulationVaccinated;



-- Create a view for simplified access to rolling vaccination data for reports or dashboards
CREATE VIEW PercentPopulationVaccinated AS
SELECT dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations, 
    SUM(vac.new_vaccinations) OVER (PARTITION BY dea.location 
    ORDER BY dea.location, dea.date) 
    AS RollingPeopleVaccinated
    FROM deaths AS dea
    JOIN vaccinations AS vac
    ON dea.date = vac.date
    AND dea.location = vac.location
    AND dea.continent = vac.continent
WHERE dea.continent IS NOT NULL;