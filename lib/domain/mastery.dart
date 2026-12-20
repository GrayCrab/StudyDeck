import 'time.dart';

const ranks = ['初学者', '初窥门径', '渐入佳境', '熟练掌握', '精通', '大师', '宗师', '传奇'];
const steps = [0, 5, 10, 25, 50, 100, 200, 500];
int mastery(int ms) => steps.lastIndexWhere((h) => ms >= h * hour);
