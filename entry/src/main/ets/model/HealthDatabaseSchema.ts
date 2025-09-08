export const CREATE_TABLE_STATEMENTS = [
  `CREATE TABLE IF NOT EXISTS user_profile (
    user_id INTEGER PRIMARY KEY AUTOINCREMENT, -- 用户唯一标识符
    username TEXT NOT NULL, -- 用户名
    daily_calorie_goal INTEGER DEFAULT 2000, -- 每日活动卡路里目标
    created_at TEXT -- 用户创建时间 (ISO8601 格式)
  );`,
  `CREATE TABLE IF NOT EXISTS activities (
    activity_id INTEGER PRIMARY KEY AUTOINCREMENT, -- 活动唯一标识符
    user_id INTEGER NOT NULL, -- 用户ID，外键关联 user_profile 表
    activity_type TEXT NOT NULL, -- 运动类型，如 '步行训练', '跑步训练', '单车训练', '正念', '活动', '训练与练习'
    start_time TEXT  ,-- 活动开始时间 (ISO8601 格式)
    end_time TEXT , -- 活动结束时间 (ISO8601 格式)
    duration_minutes INTEGER, -- 持续时间（分钟）
    distance_km REAL, -- 距离（公里）
    calories_burned INTEGER, -- 燃烧卡路里（千卡）
    steps_count INTEGER, -- 步数
    elevation_gain_meters INTEGER, -- 爬升高度（米）
    description TEXT, -- 训练或练习的文字描述
    walking_pace REAL, -- 步行配速 (分钟/公里)
    running_pace REAL, -- 跑步配速 (分钟/公里)
    cycling_pace REAL, -- 单车配速 (分钟/公里)
    FOREIGN KEY (user_id) REFERENCES user_profile(user_id)
  );`,
  `CREATE TABLE IF NOT EXISTS awards (
    award_id INTEGER PRIMARY KEY AUTOINCREMENT, -- 奖章唯一标识符
    award_name TEXT NOT NULL UNIQUE, -- 奖章名称
    award_description TEXT, -- 奖章描述
    target_value INTEGER, -- 达成奖章所需的目标值
    target_unit TEXT, -- 目标单位，如 '次活动', '天'
    image_path TEXT -- 奖章图片路径
  );`,
  `CREATE TABLE IF NOT EXISTS user_awards (
    user_award_id INTEGER PRIMARY KEY AUTOINCREMENT, -- 用户奖章记录唯一标识符
    user_id INTEGER NOT NULL, -- 用户ID，外键关联 user_profile 表
    award_id INTEGER NOT NULL, -- 奖章ID，外键关联 awards 表
    current_progress INTEGER DEFAULT 0, -- 用户当前进度
    is_earned INTEGER DEFAULT 0, -- 是否已获得奖章 (0为否，1为是)
    earned_date TEXT, -- 获得奖章的日期 (ISO8601 格式, 可为空)

    FOREIGN KEY (user_id) REFERENCES user_profile(user_id),
    FOREIGN KEY (award_id) REFERENCES awards(award_id)
  );`
];

export const INSERT_DEFAULT_DATA_STATEMENTS = [
  // 用户
  `INSERT INTO user_profile (username, daily_calorie_goal, created_at) VALUES ('默认用户', 1000, '2025-06-01T00:00:00Z');`,

  // 步行训练（本月30天，含本周7天，含今天）
  `INSERT INTO activities (user_id, activity_type, start_time, end_time, duration_minutes, distance_km, calories_burned, steps_count, elevation_gain_meters, description, walking_pace, running_pace, cycling_pace) VALUES
    (1, '步行训练', '2025-06-16T07:00:00Z', '2025-06-16T07:30:00Z', 30, 3.0, 30, 3000, 10, '牛马的一天', 15.0, NULL, NULL),
    (1, '步行训练', '2025-06-15T07:00:00Z', '2025-06-15T07:30:00Z', 30, 5.0, 80, 5000, 20, '牛的一天', 13.0, NULL, NULL),
    (1, '步行训练', '2025-06-14T07:00:00Z', '2025-06-14T07:30:00Z', 30, 2.5, 24, 3600, 10, '步行1', 16.5, NULL, NULL),
    (1, '步行训练', '2025-06-13T07:00:00Z', '2025-06-13T07:30:00Z', 30, 2.1, 20, 3200, 10, '步行2', 18.0, NULL, NULL),
    (1, '步行训练', '2025-06-12T07:00:00Z', '2025-06-12T07:30:00Z', 30, 2.4, 23, 3500, 10, '步行3', 16.8, NULL, NULL),
    (1, '步行训练', '2025-06-10T07:00:00Z', '2025-06-10T07:30:00Z', 30, 2.0, 19, 3100, 10, '步行4', 18.2, NULL, NULL),
    (1, '步行训练', '2025-06-05T07:00:00Z', '2025-06-05T07:30:00Z', 30, 2.3, 22, 3400, 10, '步行5', 17.0, NULL, NULL),
    (1, '步行训练', '2025-05-20T07:00:00Z', '2025-05-20T07:30:00Z', 30, 2.1, 20, 3000, 10, '上月步行', 18.0, NULL, NULL)
  ;`,

  // 跑步训练（本月、本周、今天）
  `INSERT INTO activities (user_id, activity_type, start_time, end_time, duration_minutes, distance_km, calories_burned, steps_count, elevation_gain_meters, description, walking_pace, running_pace, cycling_pace) VALUES
    (1, '跑步训练', '2025-06-14T18:00:00Z', '2025-06-14T18:30:00Z', 30, 4.3, 53, 0, 15, '今日夜跑', NULL, 7.1, NULL),
    (1, '跑步训练', '2025-06-16T18:00:00Z', '2025-06-16T18:30:00Z', 30, 4.3, 53, 0, 15, '今日夜跑', NULL, 7.1, NULL),
    (1, '跑步训练', '2025-06-12T18:00:00Z', '2025-06-12T18:30:00Z', 30, 4.1, 51, 0, 15, '本周夜跑', NULL, 7.4, NULL),
    (1, '跑步训练', '2025-06-05T18:00:00Z', '2025-06-05T18:30:00Z', 30, 4.0, 50, 0, 15, '本月夜跑', NULL, 7.5, NULL),
    (1, '跑步训练', '2025-05-25T18:00:00Z', '2025-05-25T18:30:00Z', 30, 4.2, 52, 0, 15, '上月夜跑', NULL, 7.2, NULL)
  ;`,

  // 单车训练（本月、本周、今天）
  `INSERT INTO activities (user_id, activity_type, start_time, end_time, duration_minutes, distance_km, calories_burned, steps_count, elevation_gain_meters, description, walking_pace, running_pace, cycling_pace) VALUES
    (1, '单车训练', '2025-06-16T08:00:00Z', '2025-06-16T08:45:00Z', 45, 13.5, 85, 0, 0, '今日骑行', NULL, NULL, 3.2),
    (1, '单车训练', '2025-06-14T08:00:00Z', '2025-06-14T08:45:00Z', 45, 13.5, 85, 0, 0, '今日骑行', NULL, NULL, 3.2),
    (1, '单车训练', '2025-06-11T08:00:00Z', '2025-06-11T08:45:00Z', 45, 12.0, 80, 0, 0, '本周骑行', NULL, NULL, 3.5),
    (1, '单车训练', '2025-06-03T08:00:00Z', '2025-06-03T08:45:00Z', 45, 11.0, 78, 0, 0, '本月骑行', NULL, NULL, 3.7),
    (1, '单车训练', '2025-05-28T08:00:00Z', '2025-05-28T08:45:00Z', 45, 10.5, 75, 0, 0, '上月骑行', NULL, NULL, 3.8)
  ;`,

  // 正念（本月、本周、今天）
  `INSERT INTO activities (user_id, activity_type, start_time, end_time, duration_minutes, distance_km, calories_burned, steps_count, elevation_gain_meters, description, walking_pace, running_pace, cycling_pace) VALUES
    (1, '正念', '2025-06-14T09:00:00Z', '2025-06-14T09:20:00Z', 20, 0, 10, 0, 0, '今日冥想', NULL, NULL, NULL),
    (1, '正念', '2025-06-10T09:00:00Z', '2025-06-10T09:15:00Z', 15, 0, 7, 0, 0, '本周冥想', NULL, NULL, NULL),
    (1, '正念', '2025-06-02T09:00:00Z', '2025-06-02T09:10:00Z', 10, 0, 5, 0, 0, '本月冥想', NULL, NULL, NULL),
    (1, '正念', '2025-05-29T09:00:00Z', '2025-05-29T09:10:00Z', 10, 0, 5, 0, 0, '上月冥想', NULL, NULL, NULL)
  ;`,

  // 训练与练习（本月、本周、今天）
  `INSERT INTO activities (user_id, activity_type, start_time, end_time, duration_minutes, distance_km, calories_burned, steps_count, elevation_gain_meters, description, walking_pace, running_pace, cycling_pace) VALUES
    (1, '训练与练习', '2025-06-14T10:00:00Z', '2025-06-14T10:30:00Z', 30, 0, 32, 0, 0, '今日核心训练', NULL, NULL, NULL),
    (1, '训练与练习', '2025-06-12T10:00:00Z', '2025-06-12T10:30:00Z', 30, 0, 30, 0, 0, '本周力量训练', NULL, NULL, NULL),
    (1, '训练与练习', '2025-06-04T10:00:00Z', '2025-06-04T10:30:00Z', 30, 0, 28, 0, 0, '本月拉伸', NULL, NULL, NULL),
    (1, '训练与练习', '2025-05-27T10:00:00Z', '2025-05-27T10:30:00Z', 30, 0, 25, 0, 0, '上月训练', NULL, NULL, NULL)
  ;`,

  // 奖章
  `INSERT INTO awards (award_name, award_description, target_value, target_unit, image_path) VALUES
    ('最坚持奖', '连续坚持多日运动', 8, '天', 'common/images/award_most_persistent.png'),
    ('步数达人', '单日步数超过10000', 10000, '步', 'common/images/award_go_go_go.png'),
    ('跑步健将', '累计跑步50公里', 50, '公里', 'common/images/award_running_champion.png');`,

  // 用户奖章
  `INSERT INTO user_awards (user_id, award_id, current_progress, is_earned, earned_date) VALUES
    (1, 1, 5, 0, NULL),
    (1, 2, 10000, 1, '2025-06-18T21:00:00Z'),
    (1, 3, 50, 1, '2025-06-17T20:00:00Z');`
]; 