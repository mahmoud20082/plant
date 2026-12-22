package com.example.demo.service;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/** Allows irrigation records without a soil sensor reading on existing databases. */
@Component
public class DatabaseSchemaMigration implements ApplicationRunner {
    private final JdbcTemplate jdbc;

    public DatabaseSchemaMigration(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    public void run(ApplicationArguments args) {
        jdbc.execute("ALTER TABLE irrigation_logs ALTER COLUMN soil_moisture DROP NOT NULL");
        jdbc.update("UPDATE irrigation_logs SET soil_moisture = NULL WHERE notes = ?",
                "Irrigation recorded without a soil sensor reading.");
    }
}
