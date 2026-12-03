package com.javacourse.config;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/** Idempotent additions for existing MySQL databases. */
@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 10)
public class CourseFeatureSchemaUpgrade implements ApplicationRunner {
    private final JdbcTemplate jdbc;

    public CourseFeatureSchemaUpgrade(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    public void run(ApplicationArguments args) {
        addColumnIfMissing("learning_progress", "reading_section", "VARCHAR(24)");
        addColumnIfMissing("learning_progress", "reading_recorded_at", "BIGINT NOT NULL DEFAULT 0");
        addColumnIfMissing("learning_progress", "self_check_stage", "SMALLINT NOT NULL DEFAULT 0");
        addColumnIfMissing("learning_progress", "review_pending", "SMALLINT NOT NULL DEFAULT 0");

        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS generated_course (
                    id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
                    owner_id BIGINT NOT NULL,
                    title VARCHAR(160) NOT NULL,
                    status VARCHAR(20) NOT NULL DEFAULT 'DRAFT',
                    source_name VARCHAR(255),
                    source_url VARCHAR(1000),
                    source_text LONGTEXT,
                    course_json LONGTEXT NOT NULL,
                    share_token VARCHAR(64),
                    share_revoked SMALLINT NOT NULL DEFAULT 0,
                    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    CONSTRAINT fk_generated_owner FOREIGN KEY (owner_id) REFERENCES app_user(id) ON DELETE CASCADE
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
                """);
        createIndexIfMissing("generated_course", "idx_generated_owner", false, "owner_id, updated_at");
        createIndexIfMissing("generated_course", "uk_generated_share", true, "share_token");

        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS learning_activity (
                    id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
                    user_id BIGINT NOT NULL,
                    lesson_id BIGINT NOT NULL,
                    session_key VARCHAR(64) NOT NULL,
                    activity_date DATE NOT NULL DEFAULT (CURRENT_DATE),
                    session_seconds INT NOT NULL DEFAULT 0,
                    total_seconds INT NOT NULL DEFAULT 0,
                    completed SMALLINT NOT NULL DEFAULT 0,
                    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    CONSTRAINT fk_activity_user FOREIGN KEY (user_id) REFERENCES app_user(id) ON DELETE CASCADE,
                    CONSTRAINT fk_activity_lesson FOREIGN KEY (lesson_id) REFERENCES lesson(id) ON DELETE CASCADE
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
                """);
        createIndexIfMissing("learning_activity", "uk_activity_session_day", true, "user_id, lesson_id, session_key, activity_date");
        createIndexIfMissing("learning_activity", "idx_activity_user_day", false, "user_id, activity_date");

        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS learning_session (
                    id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
                    user_id BIGINT NOT NULL,
                    lesson_id BIGINT NOT NULL,
                    session_key VARCHAR(64) NOT NULL,
                    last_seconds INT NOT NULL DEFAULT 0,
                    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    CONSTRAINT fk_learning_session_user FOREIGN KEY (user_id) REFERENCES app_user(id) ON DELETE CASCADE,
                    CONSTRAINT fk_learning_session_lesson FOREIGN KEY (lesson_id) REFERENCES lesson(id) ON DELETE CASCADE
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
                """);
        createIndexIfMissing("learning_session", "uk_learning_session_key", true, "user_id, lesson_id, session_key");

        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS user_ai_config (
                    user_id BIGINT NOT NULL PRIMARY KEY,
                    base_url VARCHAR(1000) NOT NULL,
                    model VARCHAR(160) NOT NULL,
                    encrypted_key TEXT NOT NULL,
                    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    CONSTRAINT fk_user_ai_config_user FOREIGN KEY (user_id) REFERENCES app_user(id) ON DELETE CASCADE
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
                """);
    }

    private void addColumnIfMissing(String table, String column, String definition) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM information_schema.columns "
                        + "WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?",
                Integer.class, table, column);
        if (count == null || count == 0) {
            jdbc.execute("ALTER TABLE " + table + " ADD COLUMN " + column + " " + definition);
        }
    }

    private void createIndexIfMissing(String table, String indexName, boolean unique, String columns) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM information_schema.statistics "
                        + "WHERE table_schema = DATABASE() AND table_name = ? AND index_name = ?",
                Integer.class, table, indexName);
        if (count == null || count == 0) {
            String kind = unique ? "UNIQUE INDEX " : "INDEX ";
            jdbc.execute("CREATE " + kind + indexName + " ON " + table + " (" + columns + ")");
        }
    }
}
