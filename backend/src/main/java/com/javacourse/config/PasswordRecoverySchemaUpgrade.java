package com.javacourse.config;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

@Component
public class PasswordRecoverySchemaUpgrade implements ApplicationRunner {
    private final JdbcTemplate jdbc;

    public PasswordRecoverySchemaUpgrade(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    public void run(ApplicationArguments args) {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS user_password_recovery (
                    user_id BIGINT PRIMARY KEY,
                    code_hash CHAR(64) NOT NULL,
                    FOREIGN KEY (user_id) REFERENCES app_user(id) ON DELETE CASCADE
                )
                """);
    }
}
