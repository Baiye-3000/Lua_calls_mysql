-- 创建数据库
CREATE DATABASE IF NOT EXISTS lua_crud_test
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_unicode_ci;

USE lua_crud_test;

-- 创建 users 表
CREATE TABLE IF NOT EXISTS users (
    id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name       VARCHAR(100) NOT NULL,
    email      VARCHAR(255) NOT NULL,
    created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 插入种子数据（email 重复时只更新 name）
INSERT INTO users (name, email) VALUES
    ('张三', 'zhang@example.com'),
    ('李四', 'li@example.com')
ON DUPLICATE KEY UPDATE name = VALUES(name);
