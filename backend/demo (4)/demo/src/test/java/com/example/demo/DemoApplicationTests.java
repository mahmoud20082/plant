package com.example.demo;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.Assertions;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;

@SpringBootTest
class DemoApplicationTests {
	@Autowired
	JdbcTemplate jdbc;

	@Test
	void contextLoads() {
	}

	@Test
	void irrigationMoistureCanBeMissingWithoutInventingAReading() {
		String nullable = jdbc.queryForObject(
				"SELECT IS_NULLABLE FROM INFORMATION_SCHEMA.COLUMNS "
						+ "WHERE LOWER(TABLE_NAME) = 'irrigation_logs' "
						+ "AND LOWER(COLUMN_NAME) = 'soil_moisture'",
				String.class);
		Assertions.assertEquals("YES", nullable);
	}

}
