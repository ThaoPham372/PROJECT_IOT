# IoT Telemetry Dashboard

A production-ready Java Servlet/JSP application that reads IoT telemetry data from Azure SQL Database and displays it on a real-time dashboard with Server-Sent Events (SSE) for live updates.

## Features

- **Real-time Dashboard**: Live monitoring of AQI, PM2.5, Temperature, and Humidity
- **Time Series Charts**: Interactive Chart.js visualizations with multiple time ranges
- **Server-Sent Events**: Real-time data streaming without page refresh
- **Time Filtering**: Quick ranges (1h, 6h, 24h, 7d) and custom datetime picker
- **REST API**: JSON endpoints for time series data
- **Responsive Design**: Mobile-friendly dashboard
- **Production Ready**: Connection pooling, error handling, logging

## Architecture

### Backend Components

- **Model Layer**: `Telemetry.java` - POJO for telemetry data
- **DAO Layer**: `TelemetryDAO.java` - JDBC operations with HikariCP connection pooling
- **Service Layer**: `TelemetryService.java` - Business logic and data aggregation
- **Controller Layer**: 
  - `TelemetryServlet.java` - REST API for time series data
  - `SseStreamServlet.java` - Server-Sent Events for real-time updates
- **Configuration**: `DatabaseConfig.java` - Environment-based configuration

### Frontend

- **Dashboard**: Single JSP page with vanilla JavaScript and Chart.js
- **Real-time Updates**: EventSource API for SSE connection
- **Responsive UI**: CSS Grid and Flexbox for mobile compatibility

## Database Schema

```sql
CREATE TABLE Telemetry (
  id BIGINT IDENTITY PRIMARY KEY,
  device_id VARCHAR(64) NOT NULL,
  ts DATETIME2 NOT NULL,
  humidity FLOAT NULL,
  temperature FLOAT NULL,
  aqi INT NULL,
  pm25 FLOAT NULL
);

CREATE INDEX IX_Telemetry_device_ts ON Telemetry(device_id, ts);
```

## API Endpoints

### GET `/api/series`

Returns time series data with aggregation.

**Parameters:**
- `deviceId` (optional) - Device identifier (defaults to configured default)
- `from` (optional) - Start time in ISO 8601 format
- `to` (optional) - End time in ISO 8601 format  
- `bucket` (optional) - Aggregation bucket: `1m`, `5m`, `15m`, `1h` (default: `5m`)

**Example:**
```bash
curl "http://localhost:8080/aqi-dashboard/api/series?deviceId=esp32-01&from=2025-10-29T00:00:00Z&to=2025-10-29T06:00:00Z&bucket=5m"
```

**Response:**
```json
{
  "deviceId": "esp32-01",
  "from": "2025-10-29T00:00:00Z",
  "to": "2025-10-29T06:00:00Z",
  "bucket": "5m",
  "series": [
    {
      "ts": "2025-10-29T05:55:00Z",
      "aqi": 42,
      "pm25": 8.1,
      "temperature": 27.4,
      "humidity": 58.2
    }
  ]
}
```

### GET `/sse/stream`

Server-Sent Events stream for real-time updates.

**Parameters:**
- `deviceId` (optional) - Device identifier

**Events:**
```
event: connected
data: {"message":"Connected to telemetry stream","deviceId":"esp32-01"}

event: data  
data: {"ts":"2025-10-29T06:01:12Z","aqi":41,"pm25":8.0,"temperature":27.3,"humidity":58.0}
```

## Setup and Deployment

### Prerequisites

- Java 11+
- Apache Tomcat 9+
- Azure SQL Database or SQL Server
- Maven 3.6+

### Configuration

1. **Copy environment template:**
   ```bash
   cp env.example .env
   ```

2. **Configure database connection:**
   ```bash
   # Set environment variables
   export AZ_SQL_JDBC_URL="jdbc:sqlserver://your-server.database.windows.net:1433;database=your-database;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;"
   export AZ_SQL_USER="your-username"
   export AZ_SQL_PASS="your-password"
   export DEFAULT_DEVICE_ID="esp32-01"
   export SSE_POLL_SECONDS="5"
   ```

3. **Alternative: JNDI Configuration (Tomcat)**
   
   Add to `$CATALINA_HOME/conf/context.xml`:
   ```xml
   <Resource name="jdbc/TelemetryDB" 
             auth="Container"
             type="javax.sql.DataSource"
             maxTotal="20" 
             maxIdle="5"
             maxWaitMillis="10000"
             username="your-username" 
             password="your-password"
             driverClassName="com.microsoft.sqlserver.jdbc.SQLServerDriver"
             url="jdbc:sqlserver://your-server.database.windows.net:1433;database=your-database;encrypt=true"/>
   ```

### Build and Deploy

1. **Build WAR file:**
   ```bash
   mvn clean package
   ```

2. **Deploy to Tomcat:**
   ```bash
   cp target/aqi-dashboard-1.0.0.war $CATALINA_HOME/webapps/
   ```

3. **Start Tomcat:**
   ```bash
   $CATALINA_HOME/bin/startup.sh
   ```

4. **Access dashboard:**
   ```
   http://localhost:8080/aqi-dashboard/
   ```

### NetBeans Deployment

1. Open project in NetBeans
2. Configure Tomcat server (Tools → Servers → Add Server)
3. Set environment variables in project properties or system
4. Right-click project → Run

## Testing

### Smoke Test

```java
@Test
public void testDatabaseConnection() {
    TelemetryDAO dao = new TelemetryDAO();
    assertTrue("Database connection failed", dao.testConnection());
    
    long count = dao.countRecentRecords("esp32-01");
    assertTrue("Should return non-negative count", count >= 0);
}
```

### API Testing

```bash
# Test time series API
curl -v "http://localhost:8080/aqi-dashboard/api/series?deviceId=esp32-01"

# Test SSE stream
curl -v -H "Accept: text/event-stream" "http://localhost:8080/aqi-dashboard/sse/stream?deviceId=esp32-01"
```

### Sample Data Insert

```sql
INSERT INTO Telemetry (device_id, ts, humidity, temperature, aqi, pm25) VALUES
('esp32-01', GETUTCDATE(), 58.2, 27.4, 42, 8.1),
('esp32-01', DATEADD(MINUTE, -5, GETUTCDATE()), 59.1, 27.2, 45, 8.5),
('esp32-01', DATEADD(MINUTE, -10, GETUTCDATE()), 60.0, 27.0, 48, 9.2);
```

## Configuration Options

| Environment Variable | Default | Description |
|---------------------|---------|-------------|
| `AZ_SQL_JDBC_URL` | - | JDBC connection string (required) |
| `AZ_SQL_USER` | - | Database username (required) |
| `AZ_SQL_PASS` | - | Database password (required) |
| `DEFAULT_DEVICE_ID` | `esp32-01` | Default device ID for queries |
| `SSE_POLL_SECONDS` | `5` | SSE polling interval in seconds |

## Performance Considerations

- **Connection Pooling**: HikariCP with configurable pool size
- **Query Optimization**: Time-based indexing and aggregation
- **SSE Efficiency**: Polling with deduplication by timestamp
- **Frontend**: Chart data limited to 100 points for performance
- **Caching**: Browser caching disabled for real-time data

## Security

- **Input Validation**: All parameters validated and sanitized
- **SQL Injection**: Prepared statements used throughout
- **Error Handling**: Safe error messages without sensitive data exposure
- **CORS**: Disabled by default (same-origin only)

## Monitoring and Logging

- **SLF4J Logging**: Configurable log levels
- **Health Checks**: Database connectivity testing
- **Connection Monitoring**: Active SSE connection tracking
- **Error Tracking**: Comprehensive error logging

## Troubleshooting

### Common Issues

1. **Database Connection Failed**
   - Verify JDBC URL, username, and password
   - Check firewall rules for Azure SQL
   - Ensure database exists and is accessible

2. **SSE Not Working**
   - Check browser console for JavaScript errors
   - Verify servlet async support is enabled
   - Check server logs for SSE servlet errors

3. **No Data Displayed**
   - Verify telemetry data exists in database
   - Check device ID configuration
   - Review API response in browser network tab

### Logs Location

- **Tomcat**: `$CATALINA_HOME/logs/catalina.out`
- **Application**: Configure SLF4J appender as needed

## License

This project is licensed under the MIT License.


