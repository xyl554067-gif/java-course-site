-- ============================================================================
-- Java 课程介绍网站 — MySQL 8.0 数据库结构
-- 目标版本: MySQL 8.0+ (InnoDB, utf8mb4_unicode_ci)
-- ============================================================================

-- ---------- 用户与登录 ----------
CREATE TABLE IF NOT EXISTS app_user (
    id            BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    username      VARCHAR(64)  NOT NULL,
    password_hash VARCHAR(128) NOT NULL,
    salt          VARCHAR(32)  NOT NULL,
    nickname      VARCHAR(64),
    email         VARCHAR(128),
    avatar        VARCHAR(255),
    role          VARCHAR(20)  NOT NULL DEFAULT 'student',
    status        VARCHAR(20)  NOT NULL DEFAULT 'active',
    last_login_at DATETIME,
    created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_app_user_username (username),
    KEY idx_app_user_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS user_session (
    id           BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    token        VARCHAR(256) NOT NULL,
    user_id      BIGINT       NOT NULL,
    user_agent   VARCHAR(255),
    client_ip    VARCHAR(64),
    expires_at   DATETIME     NOT NULL,
    created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_user_session_token (token),
    KEY idx_user_session_user (user_id),
    KEY idx_user_session_expires (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 课程内容结构 ----------
CREATE TABLE IF NOT EXISTS course (
    id            BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    slug          VARCHAR(64)  NOT NULL,
    title         VARCHAR(160) NOT NULL,
    subtitle      VARCHAR(255),
    description   LONGTEXT,
    cover_image   VARCHAR(255),
    instructor    VARCHAR(64),
    version       VARCHAR(32),
    difficulty    VARCHAR(20)  NOT NULL DEFAULT 'BEGINNER',
    status        VARCHAR(20)  NOT NULL DEFAULT 'PUBLISHED',
    sort_order    INT          NOT NULL DEFAULT 0,
    total_lessons INT          NOT NULL DEFAULT 0,
    created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_course_slug (slug),
    KEY idx_course_status (status, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS course_module (
    id           BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    course_id    BIGINT       NOT NULL,
    title        VARCHAR(160) NOT NULL,
    summary      VARCHAR(512),
    icon         VARCHAR(64),
    sort_order   INT          NOT NULL DEFAULT 0,
    lesson_count INT          NOT NULL DEFAULT 0,
    created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_module_course (course_id, sort_order),
    CONSTRAINT fk_module_course FOREIGN KEY (course_id) REFERENCES course (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS lesson (
    id           BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    module_id    BIGINT       NOT NULL,
    title        VARCHAR(160) NOT NULL,
    slug         VARCHAR(160) NOT NULL,
    summary      VARCHAR(512),
    content      LONGTEXT,
    content_html LONGTEXT,
    duration_min INT          NOT NULL DEFAULT 0,
    difficulty   VARCHAR(20)  NOT NULL DEFAULT 'BEGINNER',
    sort_order   INT          NOT NULL DEFAULT 0,
    is_preview   SMALLINT     NOT NULL DEFAULT 0,
    view_count   INT          NOT NULL DEFAULT 0,
    created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_lesson_slug (slug),
    KEY idx_lesson_module (module_id, sort_order),
    KEY idx_lesson_difficulty (difficulty),
    CONSTRAINT fk_lesson_module FOREIGN KEY (module_id) REFERENCES course_module (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS code_snippet (
    id           BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    lesson_id    BIGINT       NOT NULL,
    language     VARCHAR(32)  NOT NULL DEFAULT 'java',
    title        VARCHAR(160),
    code_text    LONGTEXT     NOT NULL,
    explanation  TEXT,
    runnable     BOOLEAN      NOT NULL DEFAULT FALSE,
    stdin        VARCHAR(2000),
    expected_out VARCHAR(2000),
    sort_order   INT          NOT NULL DEFAULT 0,
    created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_snippet_lesson (lesson_id, sort_order),
    CONSTRAINT fk_snippet_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 课后习题（代码判题） ----------
CREATE TABLE IF NOT EXISTS code_exercise (
    id            BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    lesson_id     BIGINT,
    slug          VARCHAR(80)  NOT NULL,
    title         VARCHAR(160) NOT NULL,
    description   TEXT,
    difficulty    VARCHAR(20)  NOT NULL DEFAULT 'BEGINNER',
    language      VARCHAR(32)  NOT NULL DEFAULT 'java',
    starter_code  LONGTEXT     NOT NULL,
    solution_code LONGTEXT,
    test_cases    LONGTEXT,
    hint          TEXT,
    sort_order    INT          NOT NULL DEFAULT 0,
    created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_exercise_slug (slug),
    KEY idx_exercise_lesson (lesson_id, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 学生提交记录 ----------
CREATE TABLE IF NOT EXISTS code_submission (
    id           BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id      BIGINT,
    exercise_id  BIGINT,
    source_code  LONGTEXT    NOT NULL,
    status       VARCHAR(20) NOT NULL,
    case_results LONGTEXT,
    stdout       LONGTEXT,
    stderr       LONGTEXT,
    error_output LONGTEXT,
    passed_count INT         NOT NULL DEFAULT 0,
    total_count  INT         NOT NULL DEFAULT 0,
    duration_ms  INT         NOT NULL DEFAULT 0,
    created_at   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_sub_user (user_id, created_at),
    KEY idx_sub_exercise (exercise_id, created_at),
    CONSTRAINT fk_sub_user FOREIGN KEY (user_id) REFERENCES app_user (id) ON DELETE CASCADE,
    CONSTRAINT fk_sub_exercise FOREIGN KEY (exercise_id) REFERENCES code_exercise (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS knowledge_point (
    id          BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(80)  NOT NULL,
    category    VARCHAR(40),
    description VARCHAR(512),
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_kp_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS lesson_knowledge (
    lesson_id BIGINT NOT NULL,
    kp_id     BIGINT NOT NULL,
    PRIMARY KEY (lesson_id, kp_id),
    KEY idx_lk_kp (kp_id),
    CONSTRAINT fk_lk_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE,
    CONSTRAINT fk_lk_kp FOREIGN KEY (kp_id) REFERENCES knowledge_point (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS qa_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    lesson_id        BIGINT,
    owner_id         BIGINT,
    resource_note_id VARCHAR(80),
    question         VARCHAR(512) NOT NULL,
    answer_text      LONGTEXT,
    options_json     VARCHAR(2000),
    answer_key       VARCHAR(32),
    qa_type          VARCHAR(20)  NOT NULL DEFAULT 'SINGLE_CHOICE',
    difficulty       VARCHAR(20)  NOT NULL DEFAULT 'MEDIUM',
    created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_qa_lesson (lesson_id),
    KEY idx_qa_owner (owner_id, id),
    CONSTRAINT fk_qa_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE,
    CONSTRAINT fk_qa_owner FOREIGN KEY (owner_id) REFERENCES app_user (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS resource_file (
    id         BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    lesson_id  BIGINT,
    file_name  VARCHAR(255) NOT NULL,
    file_path  VARCHAR(512) NOT NULL,
    file_type  VARCHAR(64),
    file_size  BIGINT       NOT NULL DEFAULT 0,
    created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_res_lesson (lesson_id),
    CONSTRAINT fk_res_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 搜索索引（应用层分词） ----------
CREATE TABLE IF NOT EXISTS search_index (
    id          BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    target_type VARCHAR(20)  NOT NULL,
    target_id   BIGINT       NOT NULL,
    title       VARCHAR(200) NOT NULL,
    body_text   LONGTEXT,
    tokens      TEXT,
    ref_url     VARCHAR(255),
    updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_search_target (target_type, target_id),
    KEY idx_search_title (title)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 学习进度与收藏 ----------
CREATE TABLE IF NOT EXISTS learning_progress (
    id                  BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id             BIGINT      NOT NULL,
    lesson_id           BIGINT      NOT NULL,
    progress_pct        INT         NOT NULL DEFAULT 0,
    completed           SMALLINT    NOT NULL DEFAULT 0,
    last_seconds        INT         NOT NULL DEFAULT 0,
    total_seconds       INT         NOT NULL DEFAULT 0,
    study_count         INT         NOT NULL DEFAULT 0,
    last_session_key    VARCHAR(64),
    reading_section     VARCHAR(24),
    reading_recorded_at BIGINT      NOT NULL DEFAULT 0,
    self_check_stage    SMALLINT    NOT NULL DEFAULT 0,
    review_pending      SMALLINT    NOT NULL DEFAULT 0,
    updated_at          DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_lp_user_lesson (user_id, lesson_id),
    CONSTRAINT fk_lp_user FOREIGN KEY (user_id) REFERENCES app_user (id) ON DELETE CASCADE,
    CONSTRAINT fk_lp_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS user_favorite (
    id         BIGINT   NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id    BIGINT   NOT NULL,
    lesson_id  BIGINT   NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_uf_user_lesson (user_id, lesson_id),
    CONSTRAINT fk_uf_user FOREIGN KEY (user_id) REFERENCES app_user (id) ON DELETE CASCADE,
    CONSTRAINT fk_uf_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- AI 助教 ----------
CREATE TABLE IF NOT EXISTS ai_chat_session (
    id         BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id    BIGINT,
    title      VARCHAR(160),
    agent_key  VARCHAR(40)  NOT NULL DEFAULT 'whale',
    created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_acs_user (user_id, created_at),
    CONSTRAINT fk_acs_user FOREIGN KEY (user_id) REFERENCES app_user (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS ai_chat_message (
    id          BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    session_id  BIGINT      NOT NULL,
    role        VARCHAR(20) NOT NULL,
    content     LONGTEXT    NOT NULL,
    citations   VARCHAR(2000),
    token_usage INT         NOT NULL DEFAULT 0,
    latency_ms  INT         NOT NULL DEFAULT 0,
    created_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_acm_session (session_id, created_at),
    CONSTRAINT fk_acm_session FOREIGN KEY (session_id) REFERENCES ai_chat_session (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 生成审计 ----------
CREATE TABLE IF NOT EXISTS generation_log (
    id            BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    task_id       VARCHAR(64),
    source_type   VARCHAR(32),
    source_path   VARCHAR(512),
    model_name    VARCHAR(80),
    prompt_hash   VARCHAR(64),
    target_type   VARCHAR(32),
    target_id     BIGINT,
    result_status VARCHAR(20) NOT NULL DEFAULT 'SUCCESS',
    detail        LONGTEXT,
    created_at    DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_genlog_task (task_id),
    KEY idx_genlog_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 用户私有课程草稿与只读分享 ----------
CREATE TABLE IF NOT EXISTS generated_course (
    id            BIGINT        NOT NULL AUTO_INCREMENT PRIMARY KEY,
    owner_id      BIGINT        NOT NULL,
    title         VARCHAR(160)  NOT NULL,
    status        VARCHAR(20)   NOT NULL DEFAULT 'DRAFT',
    source_name   VARCHAR(255),
    source_url    VARCHAR(1000),
    source_text   LONGTEXT,
    course_json   LONGTEXT      NOT NULL,
    share_token   VARCHAR(64),
    share_revoked SMALLINT      NOT NULL DEFAULT 0,
    created_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_generated_owner (owner_id, updated_at),
    UNIQUE KEY uk_generated_share (share_token),
    CONSTRAINT fk_generated_owner FOREIGN KEY (owner_id) REFERENCES app_user (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 每日真实学习累积 ----------
CREATE TABLE IF NOT EXISTS learning_activity (
    id              BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id         BIGINT      NOT NULL,
    lesson_id       BIGINT      NOT NULL,
    session_key     VARCHAR(64) NOT NULL,
    activity_date   DATE        NOT NULL DEFAULT (CURRENT_DATE),
    session_seconds INT         NOT NULL DEFAULT 0,
    total_seconds   INT         NOT NULL DEFAULT 0,
    completed       SMALLINT    NOT NULL DEFAULT 0,
    updated_at      DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_activity_session_day (user_id, lesson_id, session_key, activity_date),
    KEY idx_activity_user_day (user_id, activity_date),
    CONSTRAINT fk_activity_user FOREIGN KEY (user_id) REFERENCES app_user (id) ON DELETE CASCADE,
    CONSTRAINT fk_activity_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS learning_session (
    id           BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id      BIGINT      NOT NULL,
    lesson_id    BIGINT      NOT NULL,
    session_key  VARCHAR(64) NOT NULL,
    last_seconds INT         NOT NULL DEFAULT 0,
    updated_at   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_learning_session_key (user_id, lesson_id, session_key),
    CONSTRAINT fk_learning_session_user FOREIGN KEY (user_id) REFERENCES app_user (id) ON DELETE CASCADE,
    CONSTRAINT fk_learning_session_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 账号级 AI 模型配置 ----------
CREATE TABLE IF NOT EXISTS user_ai_config (
    user_id       BIGINT        NOT NULL PRIMARY KEY,
    base_url      VARCHAR(1000) NOT NULL,
    model         VARCHAR(160)  NOT NULL,
    encrypted_key TEXT          NOT NULL,
    updated_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_user_ai_config_user FOREIGN KEY (user_id) REFERENCES app_user (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 学习视频 ----------
CREATE TABLE IF NOT EXISTS learning_video (
    id         BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    bvid       VARCHAR(12)  NOT NULL,
    source_url VARCHAR(255) NOT NULL,
    title      VARCHAR(160) NOT NULL,
    uploader   VARCHAR(100) NOT NULL,
    UNIQUE KEY uk_learning_video_bvid (bvid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS lesson_video (
    id             BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    lesson_id      BIGINT       NOT NULL,
    video_id       BIGINT       NOT NULL,
    part_number    INT          NOT NULL DEFAULT 1,
    start_seconds  INT          NOT NULL DEFAULT 0,
    label          VARCHAR(160) NOT NULL,
    recommendation VARCHAR(512),
    sort_order     INT          NOT NULL DEFAULT 0,
    UNIQUE KEY uk_lesson_video (lesson_id, video_id, part_number, start_seconds),
    CONSTRAINT fk_lv_lesson FOREIGN KEY (lesson_id) REFERENCES lesson (id) ON DELETE CASCADE,
    CONSTRAINT fk_lv_video FOREIGN KEY (video_id) REFERENCES learning_video (id) ON DELETE CASCADE,
    CONSTRAINT chk_lv_part CHECK (part_number >= 1),
    CONSTRAINT chk_lv_start CHECK (start_seconds >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 迁移版本记录 ----------
CREATE TABLE IF NOT EXISTS app_schema_migration (
    version    VARCHAR(120) NOT NULL PRIMARY KEY,
    applied_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
