# Rideau Canal Skateway — Real-Time Ice & Safety Monitoring System

A cloud-native, real-time IoT data streaming and visualization system built on Microsoft Azure to monitor ice thickness, temperature, and snow conditions along Ottawa's Rideau Canal Skateway for the National Capital Commission (NCC).

---

## Student Information

- **Name:** Angus MacGillivary
- **Student ID:** 41299672
- **Course:** CST8916 — Remote Data and Real-time Applications
- **Term:** Fall 2026
- **Repositories:**
  - **Main Documentation Repository:** `https://github.com/macg0165/rideau-canal-monitoring`
  - **Sensor Simulation Repository:** `https://github.com/macg0165/rideau-canal-sensor-simulation`
  - **Web Dashboard Repository:** `https://github.com/macg0165/rideau-canal-dashboard `

---

## Scenario Overview

### Problem Statement
The Rideau Canal Skateway spans 7.8 kilometres through downtown Ottawa and is subject to rapidly changing winter weather. Ensuring skater safety requires continuous monitoring of ice thickness, surface temperatures, and snow accumulation across multiple points along the canal so the NCC can open, caution, or close sections promptly.

### System Objectives
1. **Simulate IoT telemetry** every 10 seconds from three key Skateway locations: **Dow's Lake**, **Fifth Avenue**, and **NAC**.
2. **Ingest and process streaming data in real time** using 5-minute tumbling windows to compute statistical aggregations and evaluate safety thresholds.
3. **Persist operational data** in a low-latency NoSQL database (Azure Cosmos DB) for live dashboard queries.
4. **Archive historical data** in Azure Blob Storage partitioned by date and hour for long-term analysis.
5. **Visualize live conditions and historical trends** through a responsive web dashboard deployed to Azure App Service.

---

## System Architecture

![System Architecture Diagram](architecture/architecture-diagram.png)

### Azure Services Used
| Service | Tier / SKU | Role in System |
| :--- | :--- | :--- |
| **Azure IoT Hub** | Free (F1) | Authenticates the 3 simulated sensor devices and ingests JSON telemetry. |
| **Azure Stream Analytics** | Standard V2 (1/3 SU) | Aggregates incoming telemetry in 5-minute tumbling windows, computes safety status, and fans output to Cosmos DB and Blob Storage. |
| **Azure Cosmos DB for NoSQL** | Provisioned (Free Tier / 400 RU/s) | Stores aggregated 5-minute window documents partitioned by `/location` for fast dashboard reads. |
| **Azure Blob Storage** | Standard LRS (Hot) | Archives line-separated JSON aggregations partitioned by `YYYY/MM/DD/HH`. |
| **Azure App Service** | Linux Free (F1) | Hosts the Node.js/Express backend and Chart.js frontend dashboard. |

---

## Implementation Overview

### 1. IoT Sensor Simulation
- **Repository:** [rideau-canal-sensor-simulation](https://github.com/macg0165/rideau-canal-sensor-simulation)
- Built in Python using `azure-iot-device` and `python-dotenv`.
- Connects to three registered IoT Hub devices (`dows-lake-sensor`, `fifth-ave-sensor`, `nac-sensor`) and transmits JSON payloads every 10 seconds containing `location`, `iceThickness`, `surfaceTemperature`, `snowAccumulation`, `externalTemperature`, and UTC ISO 8601 `timestamp`.
- Configured with realistic location-specific ranges so all three safety states (`Safe`, `Caution`, `Unsafe`) are naturally exercised during testing.

### 2. Azure IoT Hub Configuration
- Provisioned in **West US** on the Free tier (8,000 messages/day).
- Registered three symmetric-key devices (`dows-lake-sensor`, `fifth-ave-sensor`, `nac-sensor`) and verified telemetry ingestion via IoT Hub Metrics.

### 3. Azure Stream Analytics Job
- **Input:** `IoTHubInput` (IoT Hub Messaging endpoint, JSON, UTF-8).
- **Outputs:** `CosmosOutput` (Cosmos DB) and `BlobOutput` (Blob Storage, line-separated JSON).
- **Safety Thresholds:**
  - **Safe:** Ice $\ge 30\text{ cm}$ AND Surface Temp $\le -2^\circ\text{C}$
  - **Caution:** Ice $\ge 25\text{ cm}$ AND Surface Temp $\le 0^\circ\text{C}$
  - **Unsafe:** All other conditions
- **Query (`stream-analytics/query.sql`):**

```sql
WITH ScoredData AS (
    SELECT
        CONCAT(location, '-', CAST(System.Timestamp() AS nvarchar(max))) AS id,
        location,
        System.Timestamp() AS [timestamp],
        AVG(iceThickness) AS avgIceThickness,
        MIN(iceThickness) AS minIceThickness,
        MAX(iceThickness) AS maxIceThickness,
        AVG(surfaceTemperature) AS avgSurfaceTemp,
        MIN(surfaceTemperature) AS minSurfaceTemp,
        MAX(surfaceTemperature) AS maxSurfaceTemp,
        MAX(snowAccumulation) AS maxSnowAccumulation,
        AVG(externalTemperature) AS avgExternalTemp,
        COUNT(*) AS readingCount,
        CASE
            WHEN MIN(iceThickness) >= 30 AND MAX(surfaceTemperature) <= -2 THEN 'Safe'
            WHEN MIN(iceThickness) >= 25 AND MAX(surfaceTemperature) <= 0 THEN 'Caution'
            ELSE 'Unsafe'
        END AS safetyStatus
    FROM IoTHubInput TIMESTAMP BY [timestamp]
    GROUP BY
        location,
        TumblingWindow(minute, 5)
)
SELECT * INTO CosmosOutput FROM ScoredData;
SELECT * INTO BlobOutput FROM ScoredData;
```

### 4. Azure Cosmos DB Setup
- **Database:** `RideauCanalDB`
- **Container:** `SensorAggregations`
- **Partition Key:** `/location`
- **Document ID:** `{location}-{timestamp}`

### 5. Azure Blob Storage Configuration
- **Container:** `historical-data`
- **Path Pattern:** `aggregations/{date}/{time}` (`YYYY/MM/DD` and `HH`)
- **Format:** Line-separated JSON (UTF-8)

### 6. Web Dashboard & Azure App Service Deployment
- **Repository:** [rideau-canal-dashboard](https://github.com/macg0165/rideau-canal-dashboard)
- **Backend:** Node.js with Express and `@azure/cosmos` exposing `/api/latest`, `/api/history`, and `/api/health`.
- **Frontend:** Vanilla HTML/CSS/JavaScript with Chart.js displaying an overall system status banner, 3 color-coded location cards, 1-hour historical trend charts, and 30-second auto-refresh.
- **Deployment:** Deployed to Azure App Service (Linux, Node LTS) with Cosmos DB credentials configured via App Service Environment Variables.

---

## Repository Links

- **Sensor Simulation Repository:** `https://github.com/macg0165/rideau-canal-sensor-simulation`
- **Web Dashboard Repository:** `https://github.com/macg0165/rideau-canal-dashboard`
- **Live Dashboard URL:** `https://rideau-canal-app-arb0erf5a7ehfbba.westus-01.azurewebsites.net/`
- **Full Links Index:** See [`LINKS.md`](LINKS.md)

---

## Video Demonstration

- **YouTube Demo (≤ 10 minutes):** `[https://youtu.be/ShBnUed1o7w?si=D8e889CMKoc7j4TA]`

The video covers the project scenario, system architecture, live end-to-end Azure Portal walkthrough (IoT Hub, Stream Analytics, Cosmos DB, Blob Storage), live dashboard demonstration, and key code walkthrough.

---

## Setup Instructions

### Prerequisites
- Microsoft Azure subscription (Azure for Students / Free Tier)
- Python 3.10+ and `pip`
- Node.js 20+ LTS and `npm`
- Azure CLI (`az`) (optional, for verification)

### High-Level Setup Steps
1. **Provision Azure Resources:** Create a resource group (`CST8916Final`) in Denmark East containing an IoT Hub (with 3 devices), Cosmos DB (`RideauCanalDB` / `SensorAggregations`), Storage Account (`historical-data`), and Stream Analytics job.
2. **Configure & Start Stream Analytics:** Add `IoTHubInput`, `CosmosOutput`, and `BlobOutput`, paste `stream-analytics/query.sql`, save, and start the job.
3. **Run the Sensor Simulator:** Follow the detailed setup in [`rideau-canal-sensor-simulation/README.md`](https://github.com/macg0165/rideau-canal-sensor-simulation) to configure `.env` with the 3 device connection strings and run `python sensor_simulator.py` for at least 30 minutes.
4. **Run & Deploy the Web Dashboard:** Follow [`rideau-canal-dashboard/README.md`](https://github.com/macg0165/rideau-canal-dashboard) to configure Cosmos DB environment variables, test locally, and deploy to Azure App Service.

---

## Results and Analysis

### System Verification Screenshots

| # | Verification Step | Screenshot |
| :-: | :--- | :--- |
| 1 | IoT Hub with 3 registered devices | ![IoT Hub Devices](screenshots/01-iot-hub-devices.png) |
| 2 | IoT Hub metrics showing telemetry received | ![IoT Hub Metrics](screenshots/02-iot-hub-metrics.png) |
| 3 | Stream Analytics query editor | ![Stream Analytics Query](screenshots/03-stream-analytics-query.png) |
| 4 | Stream Analytics job in Running state | ![Stream Analytics Running](screenshots/04-stream-analytics-running.png) |
| 5 | Cosmos DB Data Explorer with aggregated documents | ![Cosmos DB Data](screenshots/05-cosmos-db-data.png) |
| 6 | Blob Storage container with archived JSON files | ![Blob Storage Files](screenshots/06-blob-storage-files.png) |
| 7 | Web dashboard running locally | ![Dashboard Local](screenshots/07-dashboard-local.png) |
| 8 | Web dashboard deployed on Azure App Service | ![Dashboard Azure](screenshots/08-dashboard-azure.png) |

### Data Analysis & Observations
- **Safety Threshold Design (Worst-Case vs. Average):** The Stream Analytics query evaluates safety status using `MIN(iceThickness)` and `MAX(surfaceTemperature)` rather than window averages. For a safety-critical application, a fail-safe worst-case check ensures that even a brief drop in ice thickness or warming spike within a 5-minute window immediately flags the section as `Caution` or `Unsafe`, trading slightly higher sensitivity to sensor noise for skater safety.
- **Pipeline Performance:** At 3 devices transmitting every 10 seconds (18 messages/minute, 90 messages per 5-minute window), the pipeline operates well within Azure IoT Hub's Free Tier (8,000 messages/day) and Stream Analytics' 1/3 SU capacity, with end-to-end ingestion-to-processing latency under 2 seconds once caught up to live telemetry.
- **Data Persistence:** Each 5-minute tumbling window cleanly writes 3 documents (one per location) to Cosmos DB with `readingCount` ≈ 30 per location and archives matching line-separated JSON files to Blob Storage.

---

## Challenges and Solutions

1. **Stream Analytics Sample Data Metadata Collision:**
   - *Challenge:* Initial query testing in the Azure Portal failed to process sample JSON containing system metadata fields (`EventProcessedUtcTime`, `PartitionId`, `EventEnqueuedUtcTime`, `IoTHub`).
   - *Solution:* Stripped the test upload down to raw sensor payload fields and used `TIMESTAMP BY [timestamp]` so tumbling windows grouped by sensor event time rather than upload time.
2. **Cosmos DB `Owner resource does not exist` (HTTP 404) on Dashboard API:**
   - *Challenge:* The `/api/history` endpoint initially returned a 404 `Owner resource does not exist` error from `@azure/cosmos`.
   - *Solution:* Used `az cosmosdb sql database list` and `az cosmosdb sql container list` via Azure CLI to verify exact case-sensitive database (`RideauCanalDB`) and container (`SensorAggregations`) names and corrected the `.env` configuration.
3. **Keeping Historical Charts Populated Across Paused Runs:**
   - *Challenge:* Stopping the Stream Analytics job between test runs to conserve Azure credits caused strict `Date.now() - 1 hour` queries to return empty charts.
   - *Solution:* Updated `/api/history` to fetch the latest 12 five-minute aggregation windows per location (representing 1 hour of collected telemetry), ensuring consistent visualization.

---

## AI Tools Disclosure

- **Tools Used:** Google Gemini
- **Purpose:** Code generation, Stream Analytics SQL query drafting, debugging Azure CLI/Cosmos DB errors, and structuring documentation templates.
- **Extent (AI-Generated vs. My Work):**
  - *AI-Assisted:* Initial scaffolding for `sensor_simulator.py`, the Node.js/Express + Chart.js dashboard boilerplate, the single-CTE Stream Analytics SQL query structure, and the initial Markdown layout of this README.
  - *My Own Work:* Provisioning and configuring all five Azure services, registering IoT Hub devices, choosing and implementing the conservative `MIN(iceThickness)` / `MAX(surfaceTemperature)` safety logic, running and verifying the end-to-end data pipeline, troubleshooting Cosmos DB connectivity with Azure CLI, capturing/annotating all screenshots, and recording the technical walkthrough. Every line of submitted code was reviewed, tested, and understood.

---

## References

- [Azure IoT Hub Documentation](https://learn.microsoft.com/en-us/azure/iot-hub/)
- [Azure Stream Analytics Query Language Reference](https://learn.microsoft.com/en-us/stream-analytics-query/stream-analytics-query-language-reference)
- [Azure Cosmos DB JavaScript SDK (`@azure/cosmos`)](https://www.npmjs.com/package/@azure/cosmos)
- [Azure IoT Device SDK for Python (`azure-iot-device`)](https://pypi.org/project/azure-iot-device/)
- [Chart.js Documentation](https://www.chartjs.org/docs/latest/)
- [Express.js Documentation](https://expressjs.com/)