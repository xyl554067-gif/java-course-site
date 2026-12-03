package com.javacourse.controller;

import com.javacourse.model.ApiResponse;
import com.javacourse.model.dto.AuthRequest;
import com.javacourse.model.dto.AuthResult;
import com.javacourse.service.AuthService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

/**
 * 认证接口
 */
@RestController
@RequestMapping("/auth")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/login")
    public ApiResponse<AuthResult> login(@Valid @RequestBody AuthRequest req, HttpServletRequest http) {
        try {
            AuthResult r = authService.login(req, http.getHeader("User-Agent"), http.getRemoteAddr());
            return ApiResponse.ok(r);
        } catch (IllegalArgumentException e) {
            return ApiResponse.error(400, e.getMessage());
        }
    }

    @PostMapping("/register")
    public ApiResponse<AuthResult> register(@Valid @RequestBody AuthRequest req) {
        try {
            return ApiResponse.ok(authService.register(req));
        } catch (IllegalArgumentException e) {
            return ApiResponse.error(400, e.getMessage());
        }
    }

    @PostMapping("/recovery-code")
    public ApiResponse<Map<String, String>> recoveryCode(
            @Valid @RequestBody RecoveryCodeRequest request,
            HttpServletRequest http, HttpServletResponse response) {
        response.setHeader("Cache-Control", "no-store");
        try {
            String code = authService.generateRecoveryCode((Long) http.getAttribute("userId"), request.currentPassword());
            return ApiResponse.ok(Map.of("recoveryCode", code));
        } catch (IllegalArgumentException e) {
            return ApiResponse.error(400, e.getMessage());
        }
    }

    @PostMapping("/password-reset")
    public ApiResponse<Void> resetPassword(
            @Valid @RequestBody PasswordResetRequest request, HttpServletResponse response) {
        response.setHeader("Cache-Control", "no-store");
        try {
            authService.resetPassword(request.username().trim(), request.recoveryCode(), request.newPassword());
            return ApiResponse.ok();
        } catch (IllegalArgumentException e) {
            return ApiResponse.error(400, e.getMessage());
        }
    }

    @PostMapping("/logout")
    public ApiResponse<Void> logout(HttpServletRequest http) {
        authService.logout((String) http.getAttribute("sessionToken"));
        return ApiResponse.ok();
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiResponse<Void>> validationError(MethodArgumentNotValidException error) {
        String message = error.getBindingResult().getFieldErrors().stream()
                .map(field -> field.getDefaultMessage())
                .filter(value -> value != null)
                .findFirst()
                .orElse("请检查填写的内容");
        return ResponseEntity.badRequest().body(ApiResponse.error(400, message));
    }

    public record RecoveryCodeRequest(
            @NotBlank(message = "请输入当前密码")
            @Size(max = 64, message = "密码不能超过 64 个字符") String currentPassword) {}

    public record PasswordResetRequest(
            @NotBlank(message = "请输入用户名")
            @Size(min = 3, max = 32, message = "用户名应为 3–32 个字符") String username,
            @NotBlank(message = "请输入恢复码")
            @Pattern(regexp = "[A-Za-z0-9_-]{32}", message = "请输入完整的 32 位恢复码") String recoveryCode,
            @NotBlank(message = "请输入新密码")
            @Size(min = 6, max = 64, message = "新密码应为 6–64 个字符") String newPassword) {}

    @GetMapping("/me")
    public ApiResponse<Map<String, Object>> me(HttpServletRequest http) {
        Object uid = http.getAttribute("userId");
        if (uid == null) {
            return ApiResponse.error(401, "未登录");
        }
        return ApiResponse.ok(authService.currentUser((Long) uid));
    }
}
