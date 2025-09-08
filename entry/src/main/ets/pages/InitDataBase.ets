import { rdbStore } from '../entryability/EntryAbility'
import relationalStore from '@ohos.data.relationalStore';

// 定义活动数据的接口
interface ActivityData {
  user_id: number;
  activity_type: string;
  start_time: string;
  end_time: string;
  duration_minutes: number;
  distance_km: number;
  calories_burned: number;
  steps_count: number;
  elevation_gain_meters: number;
  description: string;
  walking_pace: number;
  running_pace: number;
  cycling_pace: number;
}

export class InitDataBase {
  private userId:number =1;       //默认用户id
  private static instance: InitDataBase | null = null;
  private constructor() {}
  public static getInstance(): InitDataBase {
    if (!InitDataBase.instance) {
      InitDataBase.instance = new InitDataBase();
    }
    return InitDataBase.instance;
  }

  // 检查并插入今日数据
  public async ensureTodayActivityData(): Promise<void> {
    if (!rdbStore) {
      console.error('数据库实例未初始化');
      return;
    }

    try {
      const today = new Date().toISOString().split('T')[0];
      const sql = `SELECT * FROM activities WHERE start_time LIKE '${today}%'`;
      const resultSet = await rdbStore.querySql(sql);
      
      if (resultSet.rowCount > 0) {
        console.info('今日数据已存在，无需插入');
        return;
      }

      // 准备今日默认数据
      const defaultData: ActivityData[] = [
        {
          user_id: this.userId,
          activity_type: '步行训练',
          start_time: `${today}T08:00:00Z`,
          end_time: `${today}T08:30:00Z`,
          duration_minutes: 30,
          distance_km: 2,
          calories_burned: 150,
          steps_count: 3000,
          elevation_gain_meters: 10,
          description: '早晨步行',
          walking_pace: 15,
          running_pace: 0,
          cycling_pace: 0
        },
        {
          user_id: this.userId,
          activity_type: '跑步训练',
          start_time: `${today}T09:00:00Z`,
          end_time: `${today}T09:20:00Z`,
          duration_minutes: 20,
          distance_km: 3,
          calories_burned: 150,
          steps_count: 4000,
          elevation_gain_meters: 15,
          description: '晨跑',
          walking_pace: 0,
          running_pace: 6.67,
          cycling_pace: 0
        },
        {
          user_id: this.userId,
          activity_type: '正念',
          start_time: `${today}T10:00:00Z`,
          end_time: `${today}T10:15:00Z`,
          duration_minutes: 15,
          distance_km: 0,
          calories_burned: 30,
          steps_count: 0,
          elevation_gain_meters: 0,
          description: '冥想',
          walking_pace: 0,
          running_pace: 0,
          cycling_pace: 0
        },
        {
          user_id: this.userId,
          activity_type: '单车训练',
          start_time: `${today}T11:00:00Z`,
          end_time: `${today}T11:40:00Z`,
          duration_minutes: 40,
          distance_km: 10,
          calories_burned: 200,
          steps_count: 0,
          elevation_gain_meters: 20,
          description: '骑行',
          walking_pace: 0,
          running_pace: 0,
          cycling_pace: 4
        },
        {
          user_id: this.userId,
          activity_type: '训练与练习',
          start_time: `${today}T12:00:00Z`,
          end_time: `${today}T13:00:00Z`,
          duration_minutes: 60,
          distance_km: 0,
          calories_burned: 250,
          steps_count: 0,
          elevation_gain_meters: 0,
          description: '力量训练',
          walking_pace: 0,
          running_pace: 0,
          cycling_pace: 0
        },
        {
          user_id: this.userId,
          activity_type: '趋势',
          start_time: `${today}T13:00:00Z`,
          end_time: `${today}T13:00:00Z`,
          duration_minutes: 0,
          distance_km: 0,
          calories_burned: 0,
          steps_count: 0,
          elevation_gain_meters: 0,
          description: '趋势分析',
          walking_pace: 0,
          running_pace: 0,
          cycling_pace: 0
        }
      ];

      // 插入数据
      for (const data of defaultData) {
        const valuesBucket: relationalStore.ValuesBucket = {
          user_id: data.user_id,
          activity_type: data.activity_type,
          start_time: data.start_time,
          end_time: data.end_time,
          duration_minutes: data.duration_minutes,
          distance_km: data.distance_km,
          calories_burned: data.calories_burned,
          steps_count: data.steps_count,
          elevation_gain_meters: data.elevation_gain_meters,
          description: data.description,
          walking_pace: data.walking_pace,
          running_pace: data.running_pace,
          cycling_pace: data.cycling_pace
        };
        await rdbStore.insert('activities', valuesBucket);
      }
      console.info('今日数据插入成功');
    } catch (error) {
      console.error(`插入今日数据失败: ${error.message}`);
    }
    console.info('今日数据检查完成');
  }

}

// 导出单例实例
export const initDataBase = InitDataBase.getInstance();
