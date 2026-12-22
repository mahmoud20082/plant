export type Farm = { id: number; name: string; location: string; area: number; image: string; crops: number };
export type Crop = { id: number; name: string; farm: string; stage: string; health: 'Healthy' | 'Needs attention'; moisture: number; image: string };
export const farms: Farm[] = [
  { id: 1, name: 'Green Valley Estate', location: 'Giza, Egypt', area: 48.5, image: '/assets/dashboard_fields.jpg', crops: 3 },
  { id: 2, name: 'Nile View Farm', location: 'Faiyum, Egypt', area: 32, image: '/assets/wheat.jpg', crops: 2 },
  { id: 3, name: 'Sunrise Fields', location: 'Beni Suef, Egypt', area: 26.5, image: '/assets/corn.jpg', crops: 2 },
];
export const crops: Crop[] = [
  { id: 1, name: 'Tomatoes', farm: 'Green Valley Estate', stage: 'Flowering', health: 'Healthy', moisture: 64, image: '/assets/tomatoes.jpg' },
  { id: 2, name: 'Wheat', farm: 'Nile View Farm', stage: 'Vegetative', health: 'Healthy', moisture: 58, image: '/assets/wheat.jpg' },
  { id: 3, name: 'Sweet corn', farm: 'Sunrise Fields', stage: 'Early growth', health: 'Needs attention', moisture: 31, image: '/assets/corn.jpg' },
];
export const healthTrend = [
  { month: 'Jul', healthy: 72, attention: 21, critical: 7 }, { month: 'Aug', healthy: 76, attention: 18, critical: 6 },
  { month: 'Sep', healthy: 71, attention: 23, critical: 6 }, { month: 'Oct', healthy: 82, attention: 14, critical: 4 },
  { month: 'Nov', healthy: 86, attention: 11, critical: 3 }, { month: 'Dec', healthy: 84, attention: 13, critical: 3 },
];
export const waterUsage = [
  { day: 'Mon', water: 3.8, target: 4.5 }, { day: 'Tue', water: 4.2, target: 4.5 }, { day: 'Wed', water: 3.1, target: 4.5 },
  { day: 'Thu', water: 4.7, target: 4.5 }, { day: 'Fri', water: 3.6, target: 4.5 }, { day: 'Sat', water: 2.8, target: 4.5 }, { day: 'Sun', water: 3.4, target: 4.5 },
];
export const activity = [
  { icon: 'scan', title: 'Plant scan completed', detail: 'Tomatoes · Green Valley Estate', time: '24 min ago', tone: 'green' },
  { icon: 'water', title: 'Irrigation recorded', detail: 'Wheat · 1,200 liters', time: '2 hours ago', tone: 'blue' },
  { icon: 'alert', title: 'Moisture needs attention', detail: 'Sweet corn · Sunrise Fields', time: '4 hours ago', tone: 'amber' },
  { icon: 'crop', title: 'Crop observation added', detail: 'Tomatoes · Leaves look healthy', time: 'Yesterday', tone: 'violet' },
];
