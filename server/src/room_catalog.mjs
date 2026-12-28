// Virtual, non-purchasable trial coins. No cash value or payment integration.
// Prices, welcome grant, daily grant, charisma ratio and level specs have one server source.
export const welcomeCoins=1000,dailyCoins=500,charismaRatio=0.2;
export const levelThresholds=Object.freeze([
 0,5000,25000,100000,300000,900000,2000000,5600000,12000000,30000000,
]);
export const advancedLevelSpecs=Object.freeze([
 {level:1,charisma:0,seats:4,companionSeat:false,maxModerators:2,maxDeputies:0,companyBackgrounds:0,customBackground:false,badge:'gray',badgeLabel:'رمادي'},
 {level:2,charisma:5000,seats:4,companionSeat:true,maxModerators:3,maxDeputies:0,companyBackgrounds:1,customBackground:false,badge:'yellow',badgeLabel:'أصفر'},
 {level:3,charisma:25000,seats:10,companionSeat:true,maxModerators:4,maxDeputies:0,companyBackgrounds:1,customBackground:false,badge:'orange',badgeLabel:'برتقالي'},
 {level:4,charisma:100000,seats:10,companionSeat:true,maxModerators:5,maxDeputies:0,companyBackgrounds:2,customBackground:false,badge:'diamond',badgeLabel:'ماسة'},
 {level:5,charisma:300000,seats:10,companionSeat:true,maxModerators:6,maxDeputies:1,companyBackgrounds:2,customBackground:false,badge:'purple_shield',badgeLabel:'درع بنفسجي'},
 {level:6,charisma:900000,seats:12,companionSeat:true,maxModerators:7,maxDeputies:1,companyBackgrounds:3,customBackground:false,badge:'gold_shield',badgeLabel:'درع ذهبي'},
 {level:7,charisma:2000000,seats:12,companionSeat:true,maxModerators:8,maxDeputies:2,companyBackgrounds:4,customBackground:false,badge:'flame_diamond',badgeLabel:'ماسة بأجنحة نارية'},
 {level:8,charisma:5600000,seats:18,companionSeat:true,maxModerators:8,maxDeputies:3,companyBackgrounds:4,customBackground:false,badge:'ember',badgeLabel:'جمرة مشتعلة'},
 {level:9,charisma:12000000,seats:18,companionSeat:true,maxModerators:9,maxDeputies:4,companyBackgrounds:4,customBackground:true,badge:'gold_ember',badgeLabel:'جمرة بنار ذهبية'},
 {level:10,charisma:30000000,seats:24,companionSeat:true,maxModerators:10,maxDeputies:5,companyBackgrounds:4,customBackground:true,badge:'crimson_gold',badgeLabel:'جمرة حمراء مطعمة بالذهبي'},
]);
export const roomBackgroundCatalog=Object.freeze([
 {id:'ocean',name:'المحيط الليلي',minLevel:1,company:false,custom:false},
 {id:'dusk',name:'الغروب البنفسجي',minLevel:1,company:false,custom:false},
 {id:'forest',name:'الغابة الهادئة',minLevel:1,company:false,custom:false},
 {id:'midnight',name:'منتصف الليل',minLevel:1,company:false,custom:false},
 {id:'company_aurora',name:'شفق تومي الملكي',minLevel:2,company:true,custom:false},
 {id:'company_diamond',name:'قصر الألماس',minLevel:4,company:true,custom:false},
 {id:'company_royal',name:'العرش الذهبي',minLevel:6,company:true,custom:false},
 {id:'company_phoenix',name:'أجنحة اللهب',minLevel:7,company:true,custom:false},
 {id:'custom',name:'خلفية المالك المخصصة',minLevel:9,company:false,custom:true},
]);
export const giftCatalog=Object.freeze([
 {id:'rose',effect:'petals',name:'وردة',icon:'rose',category:'شائعة',price:1,charisma:0.2},
 {id:'heart',effect:'pulse',name:'من القلب',icon:'heart',category:'شائعة',price:5,charisma:1},
 {id:'applause',effect:'confetti',name:'تصفيق',icon:'applause',category:'شائعة',price:20,charisma:4},
 {id:'cake',effect:'confetti',name:'يوم حلو',icon:'cake',category:'احتفال',price:50,charisma:10},
 {id:'diamond',effect:'crystal',name:'ألماسة',icon:'diamond',category:'مميزة',price:100,charisma:20},
 {id:'crown',effect:'royal',name:'تاج الغرفة',icon:'crown',category:'مميزة',price:250,charisma:50},
 {id:'car',effect:'road',name:'سيارة الأحلام',icon:'car',category:'مميزة',price:500,charisma:100},
 {id:'rocket',effect:'launch',name:'إلى النجوم',icon:'rocket',category:'احتفال',price:1000,charisma:200},
 {id:'bow',effect:'royal',name:'صياد الأسطوري',icon:'bow',category:'أسطورية',price:300,charisma:60},
 {id:'cat',effect:'pulse',name:'قطة مرحة',icon:'cat',category:'شائعة',price:150,charisma:30},
 {id:'hourglass',effect:'crystal',name:'ساعة الألماس',icon:'hourglass',category:'مميزة',price:100,charisma:20},
 {id:'phoenix',effect:'launch',name:'صراع الأساطير',icon:'phoenix',category:'أسطورية',price:200,charisma:40},
 {id:'throne',effect:'royal',name:'عرش السلاطين',icon:'throne',category:'ملكية',price:200,charisma:40},
 {id:'blue_rose',effect:'petals',name:'الورد الماسي',icon:'blue_rose',category:'مميزة',price:200,charisma:40},
 {id:'grimoire',effect:'crystal',name:'كتاب الأسرار',icon:'grimoire',category:'أسطورية',price:600,charisma:120},
 {id:'king_throne',effect:'royal',name:'عرش السيطرة',icon:'king_throne',category:'ملكية',price:1200,charisma:240},
]);
export function charismaFromCoins(coins){return Math.floor(Math.max(0,Number(coins)||0)*charismaRatio);}
export function levelSpec(level){return advancedLevelSpecs[Math.max(0,Math.min(advancedLevelSpecs.length-1,(Number(level)||1)-1))];}
export function roleRank(role){return {member:0,moderator:1,deputy:2,owner:3}[role]??0;}
export function isRoomStaff(role){return role==='owner'||role==='deputy'||role==='moderator';}
export function roomLevel(value){
 const xp=Math.max(0,Number(value)||0);let index=0;
 while(index<9&&xp>=levelThresholds[index+1])index++;
 const floor=levelThresholds[index],next=levelThresholds[index+1]??null,spec=advancedLevelSpecs[index];
 return {level:index+1,xp,floor,next,remaining:next===null?0:next-xp,
  progress:next===null?1:(xp-floor)/(next-floor),...spec};
}

