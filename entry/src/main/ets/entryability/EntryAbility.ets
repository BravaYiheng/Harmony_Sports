import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import relationalStore from '@ohos.data.relationalStore';
import {
  CREATE_TABLE_STATEMENTS,
  INSERT_DEFAULT_DATA_STATEMENTS
} from '../model/HealthDatabaseSchema';

const DOMAIN = 0x0000;
const TAG = 'EntryAbility';
const DB_NAME = 'health_db.db'; // 数据库文件名

// 直接导出数据库实例供其他页面使用
export let rdbStore: relationalStore.RdbStore | undefined = undefined;

export default class EntryAbility extends UIAbility {
  private async deleteDatabase(): Promise<void> {
    try {
      const context = this.context;
      await relationalStore.deleteRdbStore(context, DB_NAME);
      console.log('Database deleted successfully.');
    } catch (e) {
      console.error(`Failed to delete database: ${JSON.stringify(e)}`);
    }
  }

  private async initDatabase(): Promise<void> {
    console.log('Initializing database...');

    const context = this.context;
    const storeConfig :relationalStore.StoreConfig= {
      name: DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S3,
    };

    //更改数据库表格的时候加上，创建好后可以删除这一行
    this.deleteDatabase();

    // 如果数据库不存在，或者数据库存在但数据未插入，则创建新的数据库或插入数据
    try {
      rdbStore = await relationalStore.getRdbStore(context, storeConfig);
      console.log("数据库版本 =="+ rdbStore.version )
      if(rdbStore.version==1) { console.log("版本已经存在"); return ;}
      console.log('New database created successfully.');
      //创建表
      for (const statement of CREATE_TABLE_STATEMENTS) {
        await rdbStore.executeSql(statement);
        console.log(`Table created/checked: ${statement.substring(0, 50)}...`);
      }
      console.log('All tables created/checked.');

      // 插入默认数据（如果表为空）
      const resultSet = await rdbStore.querySql('SELECT COUNT(*) FROM user_profile;');
      if (resultSet.goToFirstRow() && resultSet.getDouble(0) === 0) {
        console.log('Inserting default data...');
        for (const statement of INSERT_DEFAULT_DATA_STATEMENTS) {
          await rdbStore.executeSql(statement);
        }
         rdbStore.version=1;
        console.log('Default data inserted.');
      } else {
        console.log('Default data already exists or table not empty. Skipping insertion.');
      }
    } catch (e) {
      console.error(`Failed to initialize database or create tables/insert data: ${JSON.stringify(e)}`);
    }
  }

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    console.log('Ability onCreate');
  }

  onDestroy(): void {
    console.log('Ability onDestroy');
  }

  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    console.log('Ability onWindowStageCreate');

    // 初始化数据库
    await this.initDatabase();

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        console.error('Failed to load the content. Cause: ' + JSON.stringify(err));
        return;
      }
      console.log('Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    console.log('Ability onWindowStageDestroy');
  }

  onForeground(): void {
    console.log('Ability onForeground');
  }

  onBackground(): void {
    console.log('Ability onBackground');
  }
}