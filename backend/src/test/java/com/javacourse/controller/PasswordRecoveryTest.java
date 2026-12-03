package com.javacourse.controller;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.javacourse.config.AppProperties;
import com.javacourse.config.PasswordRecoverySchemaUpgrade;
import com.javacourse.config.WebConfig;
import com.javacourse.repository.UserRepository;
import com.javacourse.security.AuthInterceptor;
import com.javacourse.security.TokenService;
import com.javacourse.service.AuthService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.context.junit.jupiter.web.SpringJUnitWebConfig;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.transaction.annotation.EnableTransactionManagement;
import org.springframework.web.context.WebApplicationContext;
import org.springframework.web.servlet.config.annotation.EnableWebMvc;

import javax.sql.DataSource;
import java.util.Map;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringJUnitWebConfig(PasswordRecoveryTest.Config.class)
class PasswordRecoveryTest {
    private static final String PASSWORD = "original-password";
    private static final String NEW_PASSWORD = "new-strong-password";

    @Autowired private JdbcTemplate jdbc;
    @Autowired private WebApplicationContext context;
    private final ObjectMapper json = new ObjectMapper();
    private MockMvc mvc;

    @BeforeEach
    void setUp() {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS app_user (
                    id BIGINT AUTO_INCREMENT PRIMARY KEY,
                    username VARCHAR(64) UNIQUE NOT NULL,
                    password_hash VARCHAR(128) NOT NULL, salt VARCHAR(32) NOT NULL,
                    nickname VARCHAR(64), email VARCHAR(128), avatar VARCHAR(255),
                    role VARCHAR(20), status VARCHAR(20), last_login_at TIMESTAMP,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
                """);
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS user_session (
                    token VARCHAR(256) PRIMARY KEY, user_id BIGINT NOT NULL,
                    user_agent VARCHAR(255), client_ip VARCHAR(64), expires_at TIMESTAMP NOT NULL
                )
                """);
        new PasswordRecoverySchemaUpgrade(jdbc).run(null);
        jdbc.update("DELETE FROM user_password_recovery");
        jdbc.update("DELETE FROM user_session");
        jdbc.update("DELETE FROM app_user");
        mvc = MockMvcBuilders.webAppContextSetup(context).build();
    }

    @Test
    void resetConsumesTheCodeAndRevokesOnlyTheOwnersSessions() throws Exception {
        String session = register("learner");
        String secondSession = login("learner", PASSWORD);
        String otherSession = register("other-learner");
        String replacement = generate(session, PASSWORD);
        String recoveryCode = generate(session, PASSWORD);
        assertNotEquals(replacement, recoveryCode);
        assertNotEquals(recoveryCode, jdbc.queryForObject("SELECT code_hash FROM user_password_recovery", String.class));

        assertEquals(400, resultCode(reset("learner", replacement)));
        assertEquals(400, resultCode(reset("other-learner", recoveryCode)));
        assertEquals(200, resultCode(reset("learner", recoveryCode)));
        assertEquals(400, resultCode(reset("learner", recoveryCode)));
        assertEquals(400, resultCode(send("/auth/login", credentials("learner", PASSWORD), null)));
        mvc.perform(get("/auth/me").header("Authorization", "Bearer " + session)).andExpect(status().isUnauthorized());
        mvc.perform(get("/auth/me").header("Authorization", "Bearer " + secondSession)).andExpect(status().isUnauthorized());
        mvc.perform(get("/auth/me").header("Authorization", "Bearer " + otherSession)).andExpect(status().isOk());

        String newSession = login("learner", NEW_PASSWORD);
        mvc.perform(get("/auth/me").header("Authorization", "Bearer " + newSession)).andExpect(status().isOk());
    }

    @Test
    void requiresTheCurrentPasswordAndValidatesWithoutReturningSubmittedSecrets() throws Exception {
        String session = register("learner");
        assertEquals(401, send("/auth/recovery-code", Map.of("currentPassword", PASSWORD), null).getStatus());
        assertEquals(400, resultCode(send("/auth/recovery-code", Map.of("currentPassword", "wrong"), session)));
        String code = generate(session, PASSWORD);
        var rejected = send("/auth/password-reset",
                Map.of("username", "learner", "recoveryCode", code, "newPassword", "secret".repeat(11)), null);
        assertEquals(400, rejected.getStatus());
        assertFalse(rejected.getContentAsString().contains(code));
        assertFalse(rejected.getContentAsString().contains("secret"));
        assertEquals(200, resultCode(reset("learner", code)));
    }

    @Test
    void onlyOneConcurrentRequestCanUseTheSameCode() throws Exception {
        String code = generate(register("learner"), PASSWORD);
        var start = new CountDownLatch(1);
        var workers = Executors.newFixedThreadPool(2);
        try {
            var first = workers.submit(() -> {
                start.await();
                return resultCode(reset("learner", code));
            });
            var second = workers.submit(() -> {
                start.await();
                return resultCode(reset("learner", code));
            });
            start.countDown();
            assertEquals(600, first.get(10, TimeUnit.SECONDS) + second.get(10, TimeUnit.SECONDS));
        } finally {
            workers.shutdownNow();
        }
    }

    private Map<String, String> credentials(String username, String password) {
        return Map.of("username", username, "password", password);
    }

    private String register(String username) throws Exception {
        return value(send("/auth/register", credentials(username, PASSWORD), null), "token");
    }

    private String login(String username, String password) throws Exception {
        return value(send("/auth/login", credentials(username, password), null), "token");
    }

    private String generate(String token, String currentPassword) throws Exception {
        var response = send("/auth/recovery-code", Map.of("currentPassword", currentPassword), token);
        assertEquals("no-store", response.getHeader("Cache-Control"));
        String code = value(response, "recoveryCode");
        assertEquals(32, code.length());
        return code;
    }

    private MockHttpServletResponse reset(String username, String code) throws Exception {
        return send("/auth/password-reset",
                Map.of("username", username, "recoveryCode", code, "newPassword", NEW_PASSWORD), null);
    }

    private MockHttpServletResponse send(String path, Map<String, String> data, String token) throws Exception {
        MockHttpServletRequestBuilder request = post(path).contentType("application/json")
                .content(json.writeValueAsBytes(data));
        if (token != null) {
            request.header("Authorization", "Bearer " + token);
        }
        return mvc.perform(request).andReturn().getResponse();
    }

    private int resultCode(MockHttpServletResponse response) throws Exception {
        return json.readTree(response.getContentAsByteArray()).path("code").asInt();
    }

    private String value(MockHttpServletResponse response, String field) throws Exception {
        assertEquals(200, resultCode(response));
        String value = json.readTree(response.getContentAsByteArray()).path("data").path(field).asText();
        assertFalse(value.isBlank());
        return value;
    }

    @Configuration
    @EnableWebMvc
    @EnableTransactionManagement
    @Import({AuthController.class, AuthService.class, AuthInterceptor.class, TokenService.class,
            AppProperties.class, UserRepository.class, WebConfig.class})
    static class Config {
        @Bean DataSource dataSource() {
            return new DriverManagerDataSource("jdbc:h2:mem:password-recovery;MODE=MySQL;DB_CLOSE_DELAY=-1", "sa", "");
        }

        @Bean JdbcTemplate jdbc(DataSource source) {
            return new JdbcTemplate(source);
        }

        @Bean DataSourceTransactionManager transactionManager(DataSource source) {
            return new DataSourceTransactionManager(source);
        }
    }
}
