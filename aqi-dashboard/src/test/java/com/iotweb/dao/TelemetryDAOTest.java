package com.iotweb.dao;

import com.iotweb.config.DatabaseConfig;
import org.junit.Before;
import org.junit.Test;
import static org.junit.Assert.*;

/**
 * Smoke test for TelemetryDAO
 */
public class TelemetryDAOTest {
    
    private TelemetryDAO dao;
    
    @Before
    public void setUp() {
        // Only run tests if database configuration is available
        try {
            String jdbcUrl = DatabaseConfig.getConfigValue(DatabaseConfig.JDBC_URL_KEY);
            String username = DatabaseConfig.getConfigValue(DatabaseConfig.USERNAME_KEY);
            String password = DatabaseConfig.getConfigValue(DatabaseConfig.PASSWORD_KEY);
            
            if (jdbcUrl != null && username != null && password != null) {
                dao = new TelemetryDAO();
            }
        } catch (Exception e) {
            // Skip tests if database not configured
            dao = null;
        }
    }
    
    @Test
    public void testDatabaseConnection() {
        if (dao == null) {
            System.out.println("Skipping database test - no configuration found");
            return;
        }
        
        assertTrue("Database connection should be successful", dao.testConnection());
    }
    
    @Test
    public void testCountRecentRecords() {
        if (dao == null) {
            System.out.println("Skipping database test - no configuration found");
            return;
        }
        
        String deviceId = DatabaseConfig.getDefaultDeviceId();
        long count = dao.countRecentRecords(deviceId);
        
        assertTrue("Count should be non-negative", count >= 0);
        System.out.println("Recent records count for device " + deviceId + ": " + count);
    }
    
    @Test
    public void testFetchLatest() {
        if (dao == null) {
            System.out.println("Skipping database test - no configuration found");
            return;
        }
        
        String deviceId = DatabaseConfig.getDefaultDeviceId();
        
        // This may return null if no data exists, which is fine for a smoke test
        dao.fetchLatest(deviceId);
        
        // If we get here without exception, the query structure is correct
        assertTrue("fetchLatest should execute without exception", true);
    }
}


