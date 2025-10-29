package com.iotweb.dao;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * Database connection utility for local SQL Server
 * Compatible with IoT Telemetry Dashboard application
 */
public class DBConnection {
    
    // SQL Server JDBC Driver
    public static String driverName = "com.microsoft.sqlserver.jdbc.SQLServerDriver";
    
    // Local SQL Server connection string (updated to AQ_Management)
    public static String dbURL = "jdbc:sqlserver://localhost:1433;databaseName=AQ_Management;encrypt=false;trustServerCertificate=true;";
    
    // Database credentials
    public static String userDB = "sa";
    public static String passDB = "123456";
    
    // Alternative connection strings for different configurations
    public static String getConnectionString(String databaseName) {
        return String.format("jdbc:sqlserver://localhost:1433;databaseName=%s;encrypt=false;trustServerCertificate=true;", databaseName);
    }
    
    /**
     * Get database connection
     * @return Connection object or null if failed
     */
    public static Connection getConnection() {
        Connection con = null;
        try {
            Class.forName(driverName);
            con = DriverManager.getConnection(dbURL, userDB, passDB);
            System.out.println("✅ Connected to SQL Server successfully!");
            return con;
        } catch (ClassNotFoundException ex) {
            Logger.getLogger(DBConnection.class.getName()).log(Level.SEVERE, "❌ SQL Server JDBC Driver not found", ex);
        } catch (SQLException ex) {
            Logger.getLogger(DBConnection.class.getName()).log(Level.SEVERE, "❌ Database connection failed", ex);
            System.err.println("Connection failed: " + ex.getMessage());
        } catch (Exception ex) {
            Logger.getLogger(DBConnection.class.getName()).log(Level.SEVERE, "❌ Unexpected error", ex);
        }
        return null;
    }
    
    /**
     * Get connection with custom database name
     * @param databaseName Database name to connect to
     * @return Connection object or null if failed
     */
    public static Connection getConnection(String databaseName) {
        Connection con = null;
        try {
            Class.forName(driverName);
            String connectionString = getConnectionString(databaseName);
            con = DriverManager.getConnection(connectionString, userDB, passDB);
            System.out.println("✅ Connected to database: " + databaseName);
            return con;
        } catch (Exception ex) {
            Logger.getLogger(DBConnection.class.getName()).log(Level.SEVERE, "❌ Connection failed for database: " + databaseName, ex);
        }
        return null;
    }
    
    /**
     * Test database connection
     * @return true if connection successful, false otherwise
     */
    public static boolean testConnection() {
        try (Connection con = getConnection()) {
            return con != null && !con.isClosed();
        } catch (SQLException ex) {
            Logger.getLogger(DBConnection.class.getName()).log(Level.SEVERE, "❌ Connection test failed", ex);
            return false;
        }
    }
    
    /**
     * Test connection to specific database
     * @param databaseName Database name to test
     * @return true if connection successful, false otherwise
     */
    public static boolean testConnection(String databaseName) {
        try (Connection con = getConnection(databaseName)) {
            return con != null && !con.isClosed();
        } catch (SQLException ex) {
            Logger.getLogger(DBConnection.class.getName()).log(Level.SEVERE, "❌ Connection test failed for: " + databaseName, ex);
            return false;
        }
    }
    
    /**
     * Print connection information
     */
    public static void printConnectionInfo() {
        System.out.println("🔧 Database Connection Configuration:");
        System.out.println("   Driver: " + driverName);
        System.out.println("   URL: " + dbURL);
        System.out.println("   User: " + userDB);
        System.out.println("   Password: " + (passDB.isEmpty() ? "EMPTY" : "***"));
    }
    
    /**
     * Main method for testing connection
     */
    public static void main(String[] args) {
        printConnectionInfo();
        
        System.out.println("\n🧪 Testing database connection...");
        
        if (testConnection()) {
            System.out.println("✅ Connection to AQ_Management successful!");
            
            // Test if new schema tables exist
            try (Connection con = getConnection()) {
                var stmt = con.createStatement();
                var rs = stmt.executeQuery("SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME IN ('Device','SensorType','SensorData','AQI_Calculator')");
                if (rs.next()) {
                    System.out.println("📊 Core tables detected count: " + rs.getInt(1));
                }
            } catch (SQLException ex) {
                System.out.println("⚠️  New schema tables not found - run setup-local-database.sql to create them");
            }
            
        } else {
            System.out.println("❌ Connection failed!");
            System.out.println("\n🔧 Troubleshooting steps:");
            System.out.println("   1. Make sure SQL Server is running on localhost:1433");
            System.out.println("   2. Check username/password (sa/123456)");
            System.out.println("   3. Enable SQL Server Authentication");
            System.out.println("   4. Create database 'AQ_Management'");
            System.out.println("   5. Run setup-local-database.sql to create tables");
        }
    }
}
