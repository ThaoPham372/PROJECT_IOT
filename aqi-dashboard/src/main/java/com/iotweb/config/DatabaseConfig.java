package com.iotweb.config;

import com.iotweb.dao.DBConnection;
import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import javax.sql.DataSource;
import java.util.Properties;

/**
 * Database configuration and connection pool management
 * Updated for local SQL Server connection
 */
public class DatabaseConfig {
    private static final Logger logger = LoggerFactory.getLogger(DatabaseConfig.class);
    
    private static volatile HikariDataSource dataSource;
    
    // Configuration keys
    public static final String JDBC_URL_KEY = "AZ_SQL_JDBC_URL";
    public static final String USERNAME_KEY = "AZ_SQL_USER";
    public static final String PASSWORD_KEY = "AZ_SQL_PASS";
    public static final String DEFAULT_DEVICE_ID_KEY = "DEFAULT_DEVICE_ID";
    public static final String SSE_POLL_SECONDS_KEY = "SSE_POLL_SECONDS";
    
    // Default values for local SQL Server
    private static final String DEFAULT_DEVICE_ID = "ESP32_01";
    private static final int DEFAULT_SSE_POLL_SECONDS = 5;
    
    // Local SQL Server defaults
    private static final String DEFAULT_LOCAL_URL = "jdbc:sqlserver://localhost:1433;databaseName=AQ_Management;encrypt=false;trustServerCertificate=true;";
    private static final String DEFAULT_LOCAL_USER = "sa";
    private static final String DEFAULT_LOCAL_PASS = "123456";
    
    /**
     * Get or create the DataSource singleton
     */
    public static DataSource getDataSource() {
        if (dataSource == null) {
            synchronized (DatabaseConfig.class) {
                if (dataSource == null) {
                    dataSource = createDataSource();
                }
            }
        }
        return dataSource;
    }
    
    /**
     * Create HikariCP DataSource with configuration
     */
    private static HikariDataSource createDataSource() {
        try {
            // Ensure SQL Server JDBC driver is loaded
            Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
            logger.info("SQL Server JDBC driver loaded successfully");
        } catch (ClassNotFoundException e) {
            logger.error("SQL Server JDBC driver not found", e);
            throw new RuntimeException("SQL Server JDBC driver not available", e);
        }
        
        String jdbcUrl = getConfigValue(JDBC_URL_KEY);
        String username = getConfigValue(USERNAME_KEY);
        String password = getConfigValue(PASSWORD_KEY);
        
        // Use local defaults if environment variables not set
        if (jdbcUrl == null) {
            jdbcUrl = DEFAULT_LOCAL_URL;
            logger.info("Using default local SQL Server URL: {}", maskUrl(jdbcUrl));
        }
        
        if (username == null) {
            username = DEFAULT_LOCAL_USER;
            logger.info("Using default local SQL Server username: {}", username);
        }
        
        if (password == null) {
            password = DEFAULT_LOCAL_PASS;
            logger.info("Using default local SQL Server password");
        }
        
        HikariConfig config = new HikariConfig();
        config.setJdbcUrl(jdbcUrl);
        config.setUsername(username);
        config.setPassword(password);
        
        // Connection pool settings optimized for local SQL Server
        config.setMaximumPoolSize(10);
        config.setMinimumIdle(2);
        config.setConnectionTimeout(30000); // 30 seconds
        config.setIdleTimeout(600000); // 10 minutes
        config.setMaxLifetime(1800000); // 30 minutes
        
        // SQL Server specific settings for localhost
        config.addDataSourceProperty("encrypt", "false");
        config.addDataSourceProperty("trustServerCertificate", "true");
        config.addDataSourceProperty("loginTimeout", "30");
        
        logger.info("Initializing database connection pool to: {}", 
                   maskUrl(jdbcUrl));
        
        return new HikariDataSource(config);
    }
    
    /**
     * Get configuration value from environment variables or system properties
     */
    public static String getConfigValue(String key) {
        // Try environment variable first
        String value = System.getenv(key);
        if (value != null && !value.trim().isEmpty()) {
            return value.trim();
        }
        
        // Fall back to system property
        value = System.getProperty(key);
        if (value != null && !value.trim().isEmpty()) {
            return value.trim();
        }
        
        return null;
    }
    
    /**
     * Get default device ID from configuration
     */
    public static String getDefaultDeviceId() {
        String deviceId = getConfigValue(DEFAULT_DEVICE_ID_KEY);
        return deviceId != null ? deviceId : DEFAULT_DEVICE_ID;
    }
    
    /**
     * Get SSE polling interval from configuration
     */
    public static int getSsePollSeconds() {
        String pollSeconds = getConfigValue(SSE_POLL_SECONDS_KEY);
        if (pollSeconds != null) {
            try {
                return Integer.parseInt(pollSeconds);
            } catch (NumberFormatException e) {
                logger.warn("Invalid SSE_POLL_SECONDS value: {}, using default: {}", 
                           pollSeconds, DEFAULT_SSE_POLL_SECONDS);
            }
        }
        return DEFAULT_SSE_POLL_SECONDS;
    }
    
    /**
     * Test database connection using DBConnection utility
     */
    public static boolean testConnection() {
        return DBConnection.testConnection();
    }
    
    /**
     * Mask sensitive parts of JDBC URL for logging
     */
    private static String maskUrl(String url) {
        if (url == null) return null;
        // Mask password in connection string
        return url.replaceAll("password=[^;]+", "password=***");
    }
    
    /**
     * Close the data source (for cleanup)
     */
    public static void closeDataSource() {
        if (dataSource != null && !dataSource.isClosed()) {
            logger.info("Closing database connection pool");
            dataSource.close();
        }
    }
    
    /**
     * Print current configuration
     */
    public static void printConfiguration() {
        logger.info("Database Configuration:");
        logger.info("  JDBC URL: {}", maskUrl(getConfigValue(JDBC_URL_KEY)));
        logger.info("  Username: {}", getConfigValue(USERNAME_KEY));
        logger.info("  Password: {}", getConfigValue(PASSWORD_KEY) != null ? "***" : "DEFAULT");
        logger.info("  Default Device ID: {}", getDefaultDeviceId());
        logger.info("  SSE Poll Seconds: {}", getSsePollSeconds());
    }
}
