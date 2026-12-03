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
