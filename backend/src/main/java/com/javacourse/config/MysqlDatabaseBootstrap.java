package com.javacourse.config;

import com.javacourse.security.PasswordUtil;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.core.io.ClassPathResource;
import org.springframework.core.io.support.EncodedResource;
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.stereotype.Component;

import javax.sql.DataSource;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;

/** Initializes a brand-new MySQL 8.0 database before the feature-schema runners execute. */
@Component
@Order(Ordered.HIGHEST_PRECEDENCE)
public class MysqlDatabaseBootstrap implements ApplicationRunner {
    private static final Logger log = LoggerFactory.getLogger(MysqlDatabaseBootstrap.class);

    private final DataSource dataSource;
    private final String initAdminUsername;
    private final String initAdminPassword;

    public MysqlDatabaseBootstrap(
            DataSource dataSource,
            @Value("${app.bootstrap.admin-username:}") String initAdminUsername,
            @Value("${app.bootstrap.admin-password:}") String initAdminPassword) {
        this.dataSource = dataSource;
        this.initAdminUsername = initAdminUsername == null ? "" : initAdminUsername.trim();
        this.initAdminPassword = initAdminPassword == null ? "" : initAdminPassword.trim();
    }

    @Override
    public void run(ApplicationArguments args) throws Exception {
        try (Connection connection = dataSource.getConnection()) {
            String product = connection.getMetaData().getDatabaseProductName();
            if (product == null || !product.toLowerCase().contains("mysql")) {
                log.warn("Unexpected database product '{}', continuing with MySQL bootstrap", product);
            }

            if (!tableExists(connection, "app_user")) {
                log.info("Empty MySQL database detected; applying base schema and course seed data");
                ScriptUtils.executeSqlScript(connection,
                        new EncodedResource(new ClassPathResource("db/schema-mysql.sql"), StandardCharsets.UTF_8));
                ScriptUtils.executeSqlScript(connection,
                        new EncodedResource(new ClassPathResource("db/seed-mysql.sql"), StandardCharsets.UTF_8));
                log.info("MySQL base schema and course seed data initialized");
            }

            ensureInitialAdmin(connection);
        }
    }

    private void ensureInitialAdmin(Connection connection) throws Exception {
        if (initAdminUsername.isEmpty() || initAdminPassword.isEmpty()) {
            return;
        }
        try (var check = connection.prepareStatement("SELECT COUNT(*) FROM app_user WHERE username = ?")) {
            check.setString(1, initAdminUsername);
            try (var rs = check.executeQuery()) {
                if (rs.next() && rs.getInt(1) > 0) {
                    return;
                }
            }
        }
        String salt = PasswordUtil.newSalt();
        String hash = PasswordUtil.hash(initAdminPassword, salt);
        try (var insert = connection.prepareStatement(
                "INSERT INTO app_user (username, password_hash, salt, nickname, role, status) "
                        + "VALUES (?, ?, ?, '站长管理员', 'ADMIN', 'active')")) {
            insert.setString(1, initAdminUsername);
            insert.setString(2, hash);
            insert.setString(3, salt);
            insert.executeUpdate();
            log.info("Initialized bootstrap admin user '{}'", initAdminUsername);
        }
    }

    private boolean tableExists(Connection connection, String tableName) throws Exception {
        try (var statement = connection.prepareStatement(
                "SELECT COUNT(*) FROM information_schema.tables "
                        + "WHERE table_schema = DATABASE() AND table_name = ?")) {
            statement.setString(1, tableName);
            try (var result = statement.executeQuery()) {
                return result.next() && result.getInt(1) > 0;
            }
        }
    }
}
