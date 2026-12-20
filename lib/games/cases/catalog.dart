import 'rules.dart';
export 'rules.dart';
import '../../domain/time.dart';

const boxes = ['雾港箱', '赤砂箱', '深空箱'];
const names = [
  ['浮标', '潮线', '灯塔', '船锚', '潜航', '鲸歌', '暗礁', '极夜帆', '蓝洞', '风暴眼', '沉城', '海神罗盘'],
  ['盐晶', '风痕', '沙舟', '驼铃', '琥珀', '日晷', '峡谷', '赤焰环', '蜃楼', '日蚀', '熔金', '太阳王冠'],
  ['星尘', '脉冲', '轨迹', '天线', '双月', '信标', '彗尾', '星云翼', '光锥', '超新星', '引力井', '星河怀表'],
];
String itemName(Json p) => names[p['box']][p['type']];
String attributes(Json p) =>
    '${rarity[quality(p['type'])]} · ${wear(wearValue(p))} ${decimal(wearValue(p))} · 纹样 ${p['pattern'].toString().padLeft(3, '0')}';
