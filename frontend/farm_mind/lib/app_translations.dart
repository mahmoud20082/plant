const Map<String, String> _arabicText = {
  'Soil type': 'نوع التربة',
  'Unknown': 'غير محدد',
  'Sandy': 'رملية',
  'Loam': 'طميية',
  'Silt': 'غرينية',
  'Clay': 'طينية',
  'Current soil moisture (%) (optional)': 'رطوبة التربة الحالية (%) (اختياري)',
  'No reading': 'لا توجد قراءة',
  'Estimate unavailable': 'التقدير غير متاح',
  'measured': 'مقاس',
  'estimate only': 'تقديري فقط',
  'Estimated moisture': 'رطوبة التربة المقدّرة',
  'This is an estimate, not a sensor reading.': 'هذا تقدير وليس قراءة من حساس.',
  'Could not load the recommendation. Check the API connection and try again.':
      'تعذر تحميل التوصية. تحقق من اتصال الخدمة وحاول مجددًا.',
  'Connect to the FarmMind server to sign in and sync your farm data.':
      'اتصل بخادم FarmMind لتسجيل الدخول ومزامنة بيانات مزرعتك.',
  'Estimate only · not a sensor reading.': 'تقدير فقط · ليس قراءة من حساس.',
  'Record irrigation and select the farm soil type to start an estimate.':
      'سجّل موعد الري وحدد نوع تربة المزرعة لبدء التقدير.',
  'Record an irrigation and choose the farm soil type to start an estimate':
      'سجّل عملية ري واختر نوع تربة المزرعة لبدء التقدير',
  'Record each watering to start a rough estimate.':
      'سجّل مواعيد الري لبدء تقدير تقريبي.',
  'Soil type is missing. Edit the farm and select Sandy, Loam, Silt, or Clay to estimate moisture.':
      'نوع التربة غير محدد. عدّل المزرعة واختر تربة رملية أو طميية أو غرينية أو طينية للتقدير.',
  'Likely dry': 'غالبًا جافة',
  'Possibly moist': 'قد تكون رطبة',
  'Recently watered': 'تم ريها مؤخرًا',
  'The estimate suggests checking irrigation today':
      'يشير التقدير إلى ضرورة فحص الحاجة للري اليوم',
  'The estimate suggests moisture may be adequate; check before watering':
      'قد تكون الرطوبة كافية وفقًا للتقدير؛ افحص التربة قبل الري',
  'The estimate suggests recently watered soil; verify before the next irrigation':
      'وفقًا للتقدير، رُويت التربة مؤخرًا؛ تحقق منها قبل الري التالي',
  'Check the soil before watering; rain may be near':
      'افحص التربة قبل الري لاحتمال سقوط المطر قريبًا',
  'Estimate only. Based on recorded irrigation time, soil texture, crop and growth stage, temperature, and rain forecast; verify the soil by hand before watering.':
      'تقدير فقط وليس قراءة حساس. يعتمد على موعد الري المسجل ونوع التربة والمحصول ومرحلة نموه والحرارة وتوقع المطر؛ افحص التربة يدويًا قبل الري.',
  'No soil reading or recorded irrigation is available yet. Record each watering to start a rough estimate.':
      'لا توجد قراءة للتربة أو عملية ري مسجلة بعد. سجّل مواعيد الري لبدء تقدير تقريبي.',
  'Farm details': 'تفاصيل المزرعة',
  'Area': 'المساحة',
  'Crops in this farm': 'المحاصيل في هذه المزرعة',
  'Add a crop to start monitoring this farm.':
      'أضف محصولًا لبدء متابعة هذه المزرعة.',
  'Edit farm': 'تعديل المزرعة',
  'Planting date': 'تاريخ الزراعة',
  'Expected harvest date (optional)': 'موعد الحصاد المتوقع (اختياري)',
  'Choose expected harvest date': 'اختر موعد الحصاد المتوقع',
  'Clear date': 'مسح التاريخ',
  'Expected harvest': 'الحصاد المتوقع',
  'Not set': 'غير محدد',
  'Growth stage': 'مرحلة النمو',
  'Vegetative': 'النمو الخضري',
  'Leaf development': 'نمو الأوراق',
  'Flowering': 'الإزهار',
  'Fruiting': 'الإثمار',
  'Mature': 'النضج',
  'Planted': 'تاريخ الزراعة',
  'Attention': 'يحتاج متابعة',
  'View details': 'عرض التفاصيل',
  'Harvest date must be after the planting date.':
      'يجب أن يكون موعد الحصاد بعد تاريخ الزراعة.',
  'Record observation': 'تسجيل ملاحظة',
  'Describe what you noticed on the crop.': 'اكتب ما لاحظته على المحصول.',
  'Observation saved.': 'تم حفظ الملاحظة.',
  'Could not save observation': 'تعذر حفظ الملاحظة',
  'What should you check?': 'ما الذي تريد متابعته؟',
  'Reminder note': 'تفاصيل التذكير',
  'Reminder scheduled': 'تم جدولة التذكير',
  'Reminders & alerts': 'التذكيرات والتنبيهات',
  'Set a reminder to remember the next crop check.':
      'أضف تذكيرًا لموعد متابعة المحصول القادم.',
  'Add observation': 'إضافة ملاحظة',
  'Add reminder': 'إضافة تذكير',
  'Scan this crop': 'افحص هذا المحصول',
  'Reminders': 'التذكيرات',
  'Crop timeline': 'الخط الزمني للمحصول',
  'Measurements, scans, irrigation and observations will appear here.':
      'ستظهر هنا القياسات والفحوصات والري والملاحظات.',
  'Farm observation': 'ملاحظة زراعية',
  'Model confidence': 'درجة ثقة النموذج',
  'Possible symptoms': 'أعراض محتملة',
  'Preventive actions': 'إجراءات وقائية',
  'Possible disease': 'مرض محتمل',
  'No additional information was returned.': 'لم تُرجع الخدمة معلومات إضافية.',
  'Analyzed': 'تاريخ التحليل',
  '5-day forecast': 'توقعات ٥ أيام',
  'Choose farm': 'اختر المزرعة',
  'This week vs 60% target': 'هذا الأسبوع مقارنة بهدف ٦٠٪',
  'Record a soil reading to see this week’s moisture trend.':
      'سجّل قراءة للتربة لمشاهدة تغيّر الرطوبة خلال هذا الأسبوع.',
  'Logout': 'تسجيل الخروج',
  'Home': 'الرئيسية',
  'FarmMind': 'FarmMind',
  'Farms': 'المزارع',
  'Crops': 'المحاصيل',
  'History': 'السجل',
  'Profile': 'الملف الشخصي',
  'Workspace': 'مساحة العمل',
  'Manage': 'إدارة',
  'Overview': 'نظرة عامة',
  'Your fields, at a glance': 'حقولك الزراعية في لمحة سريعة',
  'Search farms and crops': 'ابحث عن المزارع والمحاصيل',
  'Type a farm or crop name': 'اكتب اسم مزرعة أو محصول',
  'No matching farms or crops': 'لا توجد مزارع أو محاصيل مطابقة',
  'Notifications': 'الإشعارات',
  'Crop monitoring': 'متابعة المحاصيل',
  'Plant scanner': 'فاحص النباتات',
  'Smart irrigation': 'الري الذكي',
  'Weather': 'الطقس',
  'Settings': 'الإعدادات',
  'Close menu': 'إغلاق القائمة',
  'Open menu': 'فتح القائمة',
  'FIELD INTELLIGENCE': 'ذكاء زراعي',
  'Local conditions for your farm': 'حالة الطقس المحلية لمزرعتك',
  'Plan around local conditions': 'خطط وفقًا للطقس المحلي',
  'Use the forecast together with your soil moisture readings before watering.':
      'راجع توقعات الطقس وقراءات رطوبة التربة قبل الري.',
  'Open irrigation planner': 'افتح مخطط الري',
  'Language': 'اللغة',
  'Choose your language': 'اختر اللغة',
  'Arabic': 'العربية',
  'English': 'الإنجليزية',
  'Sign in': 'تسجيل الدخول',
  'Welcome back': 'مرحبًا بعودتك',
  'New to FarmMind?  Create account': 'جديد على FarmMind؟  أنشئ حسابًا',
  'Connecting…': 'جارٍ الاتصال…',
  'Creating account…': 'جارٍ إنشاء الحساب…',
  'Backend unavailable. Opened local preview; data will not sync.':
      'الخادم غير متاح. فُتحت المعاينة المحلية ولن تتم مزامنة البيانات.',
  'Email or password is incorrect.':
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
  'The server could not sign you in. Try again.':
      'تعذر تسجيل الدخول إلى الخادم. حاول مجددًا.',
  'Could not create account': 'تعذر إنشاء الحساب',
  'A staple crop': 'محصول أساسي',
  'Field essential': 'أساسيات الحقل',
  'New growth': 'نمو جديد',
  'Seedling': 'شتلة',
  'Start a seedling': 'ابدأ بشتلة',
  'Sweet corn': 'ذرة حلوة',
  'Tomatoes': 'طماطم',
  'Greenhouse favorite': 'مفضل للبيوت المحمية',
  'Check a plant': 'افحص نباتًا',
  'Update soil reading': 'تحديث قراءة التربة',
  'Moisture percentage (0–100)': 'نسبة الرطوبة (٠–١٠٠)',
  'Delete farm?': 'حذف المزرعة؟',
  'Open profile': 'فتح الملف الشخصي',
  'Use current location': 'استخدم موقعي الحالي',
  'Turn on location services, then try again.':
      'فعّل خدمات الموقع ثم حاول مجددًا.',
  'Location permission was not granted.': 'لم يتم السماح بالوصول إلى الموقع.',
  'Allow location access for FarmMind in device settings.':
      'اسمح لـ FarmMind بالوصول إلى الموقع من إعدادات الجهاز.',
  'Sign in to continue caring for your farm.':
      'سجّل الدخول لمتابعة الاهتمام بمزرعتك.',
  'A healthier farm starts with a smarter plan.':
      'مزرعة أكثر صحة تبدأ بخطة أذكى.',
  'Create account': 'إنشاء حساب',
  'Create your account and bring your farm into focus.':
      'أنشئ حسابك وتابع مزرعتك بسهولة.',
  'Grow something great.': 'ازرع شيئًا رائعًا.',
  'Full name': 'الاسم بالكامل',
  'Email address': 'البريد الإلكتروني',
  'Password': 'كلمة المرور',
  'Password · at least 8 characters': 'كلمة المرور · ٨ أحرف على الأقل',
  'Offline preview is available · Connect backend for account sync':
      'يمكنك تجربة التطبيق دون اتصال · اربط الخادم لمزامنة الحساب',
  'Local preview': 'معاينة محلية',
  'FarmMind grower': 'مزارع FarmMind',
  'Good morning,': 'صباح الخير،',
  'FIELD REPORT · TODAY': 'تقرير المزرعة · اليوم',
  "Here is your farm's health overview.": 'إليك ملخصًا عن حالة مزرعتك.',
  'Scan a plant': 'افحص نباتًا',
  'AI is ready. Plant type will be identified automatically from the photo.':
      'الذكاء الاصطناعي جاهز. سيتعرف تلقائيًا على نوع النبات من الصورة.',
  'AI classifier is not ready yet.': 'نموذج الذكاء الاصطناعي غير جاهز بعد.',
  'Classifier has not loaded yet. It loads when the first valid photo is submitted.':
      'لم يتم تحميل النموذج بعد. سيُحمّل عند إرسال أول صورة صالحة.',
  'AI service status is unknown.': 'حالة خدمة الذكاء الاصطناعي غير معروفة.',
  'AI health check returned an invalid response.':
      'أعادت خدمة الذكاء الاصطناعي استجابة غير صالحة.',
  'Checking AI service…': 'جارٍ التحقق من خدمة الذكاء الاصطناعي…',
  'Selecting a crop is optional. The AI detects plant type from the uploaded image.':
      'اختيار المحصول اختياري. يتعرف الذكاء الاصطناعي على نوع النبات من الصورة.',
  'Retry AI connection': 'إعادة محاولة الاتصال بالذكاء الاصطناعي',
  'View crops': 'عرض المحاصيل',
  'Total farms': 'إجمالي المزارع',
  'Farm': 'مزرعة',
  'ha managed': 'هكتار مُدار',
  'Active crops': 'المحاصيل الحالية',
  'Across all fields': 'في جميع الحقول',
  'crops': 'محاصيل',
  'Healthy crops': 'محاصيل سليمة',
  'of crops': 'من المحاصيل',
  'Need attention': 'تحتاج إلى متابعة',
  'Review recommended': 'يُنصح بمراجعتها',
  'Crop health overview': 'ملخص صحة المحاصيل',
  'Current status across your crops': 'الحالة الحالية لمحاصيلك',
  'Share of crops by status · sample trend':
      'نسبة المحاصيل حسب الحالة · اتجاه تجريبي',
  'Example 6-month trend; monthly health history is not recorded yet.':
      'اتجاه توضيحي لستة أشهر؛ لا يتوفر سجل شهري لصحة المحاصيل بعد.',
  'Jun': 'يونيو',
  'Jul': 'يوليو',
  'Aug': 'أغسطس',
  'Sep': 'سبتمبر',
  'Oct': 'أكتوبر',
  'Nov': 'نوفمبر',
  'Healthy': 'سليم',
  'Needs attention': 'يحتاج إلى متابعة',
  'Low moisture': 'انخفاض الرطوبة',
  'Critical': 'حرج',
  'Weather today': 'طقس اليوم',
  'Feels': 'المحسوسة',
  'Humidity': 'الرطوبة',
  'Rain': 'احتمال المطر',
  'Weather unavailable': 'الطقس غير متاح',
  'Partly cloudy': 'غائم جزئيًا',
  'Cloudy': 'غائم',
  'Sunny': 'مشمس',
  'Loading forecast…': 'جارٍ تحميل التوقعات…',
  'Check connection; irrigation can use manual soil readings.':
      'تحقق من الاتصال؛ يمكنك استخدام قراءات التربة يدويًا للري.',
  'Soil moisture': 'رطوبة التربة',
  'Mon': 'الإثنين',
  'Tue': 'الثلاثاء',
  'Wed': 'الأربعاء',
  'Thu': 'الخميس',
  'Fri': 'الجمعة',
  'Sat': 'السبت',
  'Sun': 'الأحد',
  'Target': 'الهدف',
  'Moisture': 'الرطوبة',
  'Current readings · target guide 60%':
      'القراءات الحالية · المستوى المستهدف ٦٠٪',
  'Add crops and record soil readings to see moisture trends.':
      'أضف محاصيل وسجّل رطوبة التربة لمتابعة التغيّر.',
  'Recent activity': 'النشاط الأخير',
  'View all': 'عرض الكل',
  'Your crop checks and irrigation notes will appear here.':
      'ستظهر هنا فحوصات المحاصيل وملاحظات الري.',
  'Quick actions': 'إجراءات سريعة',
  'Add a farm': 'إضافة مزرعة',
  'Add a crop': 'إضافة محصول',
  'Check irrigation': 'متابعة الري',
  'My farms': 'مزارعي',
  'Manage your growing spaces': 'أدِر أماكن الزراعة لديك',
  'Make room for something green': 'ابدأ مساحة جديدة للزراعة',
  'Add your first farm to organize fields, crops, and care.':
      'أضف مزرعتك الأولى لتنظيم الحقول والمحاصيل والعناية بها.',
  'Farm name': 'اسم المزرعة',
  'Add farm': 'إضافة مزرعة',
  'FARMMIND FIELD NOTES': 'ملاحظات المزرعة · FARMMIND',
  'Giza, Egypt': 'الجيزة، مصر',
  'Grow with confidence.': 'ازرع بثقة.',
  'Keep every crop healthy, season after season.':
      'حافظ على صحة محاصيلك طوال الموسم.',
  'Location': 'الموقع',
  'Area (hectares)': 'المساحة (هكتار)',
  'Save farm': 'حفظ المزرعة',
  'Update farm': 'تحديث المزرعة',
  'Enter a name, location and positive farm area.':
      'أدخل الاسم والموقع ومساحة أكبر من صفر.',
  'My crops': 'محاصيلي',
  'Monitor growth and crop health': 'تابع النمو وصحة المحاصيل',
  'Your next great harvest starts here': 'حصادك القادم يبدأ من هنا',
  'Add a crop to start tracking its health and growth.':
      'أضف محصولًا لمتابعة صحته ونموه.',
  'Add a crop to see their health overview.': 'أضف محصولًا لعرض ملخص صحته.',
  'Crop type': 'نوع المحصول',
  'A little about this crop': 'معلومات عن المحصول',
  'Track its health as it grows.': 'تابع صحته أثناء نموه.',
  'Current soil moisture (%)': 'رطوبة التربة الحالية (%)',
  'Add crop': 'إضافة المحصول',
  'Update crop': 'تحديث المحصول',
  'No farm added yet': 'لم تُضف مزرعة بعد',
  'Add a farm first, then you can attach this crop to it.':
      'أضف مزرعة أولًا لتربط المحصول بها.',
  'Enter soil moisture from 0 to 100.': 'أدخل رطوبة التربة من ٠ إلى ١٠٠.',
  'Add a farm first to continue.': 'أضف مزرعة أولًا للمتابعة.',
  'A few details help organize your farm.':
      'بعض التفاصيل تساعدك على تنظيم مزرعتك.',
  'Set up your growing space': 'أعدّ مساحة الزراعة',
  'Crop health': 'صحة المحصول',
  'Plant health check': 'فحص صحة النبات',
  'Get a quick AI-assisted look at a leaf.':
      'احصل على تحليل مبدئي للورقة بالذكاء الاصطناعي.',
  'Focus on one clear leaf': 'صوّر ورقة واحدة بوضوح',
  'Good light helps us inspect the plant.':
      'الإضاءة الجيدة تساعد على فحص النبات.',
  'Photograph a single leaf in natural light. Avoid shadows and blurry images.':
      'صوّر ورقة واحدة في ضوء طبيعي، وتجنب الظلال والصور المهزوزة.',
  'Camera': 'الكاميرا',
  'Gallery': 'المعرض',
  'Link to a crop (optional)': 'ربط بمحصول (اختياري)',
  'Scan result': 'نتيجة الفحص',
  'AI results are possible classifications, not a confirmed diagnosis.':
      'نتائج الذكاء الاصطناعي تصنيف مبدئي وليست تشخيصًا مؤكدًا.',
  'Possible image-based classification only. This is not a confirmed diagnosis.':
      'هذا تصنيف مبدئي اعتمادًا على الصورة، وليس تشخيصًا مؤكدًا.',
  'No disease pattern was identified in the supported classes.':
      'لم يظهر نمط مرضي ضمن الفئات التي يدعمها النموذج.',
  'Continue routine monitoring and follow local crop guidance.':
      'واصل المتابعة المعتادة واتبع الإرشادات الزراعية المحلية.',
  'Separate affected leaves when practical and avoid handling healthy plants immediately afterward.':
      'اعزل الأوراق المصابة إن أمكن، وتجنب لمس النباتات السليمة بعدها مباشرة.',
  'Check several leaves and consult a local agronomist before applying treatment.':
      'افحص عدة أوراق واستشر مختصًا زراعيًا محليًا قبل استخدام أي علاج.',
  'Use locally approved prevention and treatment guidance for this crop.':
      'استخدم وسائل الوقاية والعلاج المعتمدة محليًا لهذا المحصول.',
  ' Visual image results may be inaccurate.': ' قد لا تكون نتائج الصور دقيقة.',
  'The image resembles the model class ': 'تشبه الصورة فئة النموذج: ',
  'Could not reach the analysis service. Check your connection and try again.':
      'تعذر الاتصال بخدمة التحليل. تحقق من الاتصال وحاول مجددًا.',
  'The image was not attached correctly. Choose the photo again and retry.':
      'لم تُرفق الصورة بشكل صحيح. اخترها مجددًا وحاول مرة أخرى.',
  "No image was attached. Send the plant photo as 'file' or 'image'.":
      'لم تُرفق صورة. أرسل صورة النبات لإتمام التحليل.',
  'Crop history': 'سجل المحاصيل',
  'Your farm activity over time': 'نشاط مزرعتك بمرور الوقت',
  'Your growing story starts here': 'رحلة الزراعة تبدأ هنا',
  'Crop checks and irrigation notes will show up here.':
      'ستظهر هنا فحوصات المحاصيل وملاحظات الري.',
  'Irrigation planner': 'مخطط الري',
  'Planted today': 'زُرع اليوم',
  'Crop added': 'تمت إضافة المحصول',
  'Soil moisture updated': 'تم تحديث رطوبة التربة',
  'Irrigation recorded': 'تم تسجيل الري',
  'Plant scan': 'فحص النبات',
  'Use soil readings to plan your next watering.':
      'استخدم قراءات التربة لتحديد موعد الري القادم.',
  'Recommendations are based on crop type, growth stage, soil moisture and local forecast.':
      'تعتمد التوصيات على نوع المحصول ومرحلة نموه ورطوبة التربة وتوقعات الطقس.',
  'Add a crop to receive irrigation guidance.':
      'أضف محصولًا للحصول على إرشادات الري.',
  'Record irrigation': 'تسجيل الري',
  'Record irrigation amount': 'سجّل كمية الري',
  'Water amount (litres)': 'كمية المياه (لتر)',
  'Enter a soil-moisture reading to get an irrigation recommendation.':
      'أدخل قراءة رطوبة التربة للحصول على توصية بالري.',
  'Moisture is below the crop-specific guide. Check irrigation today and consider current weather conditions.':
      'رطوبة التربة أقل من المستوى المناسب للمحصول. راجع الري اليوم وراعِ حالة الطقس.',
  'Moisture is at or above the crop-specific guide. Recheck the soil tomorrow and check the local forecast.':
      'رطوبة التربة عند المستوى المناسب للمحصول أو أعلى. أعد فحصها غدًا وراجع توقعات الطقس.',
  'Forecast is unavailable; use local weather conditions.':
      'التوقعات غير متاحة؛ اعتمد على حالة الطقس المحلية.',
  'Possible symptoms:': 'الأعراض المحتملة:',
  'Preventive actions:': 'إجراءات الوقاية:',
  'Confidence ': 'نسبة الثقة ',
  'Analyzed ': 'وقت التحليل ',
  'Possible ': 'محتمل: ',
  'moisture': 'رطوبة',
  'Edit': 'تعديل',
  'Delete': 'حذف',
  'Delete crop?': 'حذف المحصول؟',
  'Cancel': 'إلغاء',
  'Save': 'حفظ',
  'Your FarmMind account': 'حسابك في FarmMind',
  'Weather location': 'موقع الطقس',
  'Farm photography': 'صور المزرعة',
  'Images by Unsplash contributors': 'صور من مساهمي Unsplash',
  'Sign out': 'تسجيل الخروج',
  'Search': 'بحث',
  'Tomato': 'طماطم',
  'Potato': 'بطاطس',
  'Corn': 'ذرة',
  'Wheat': 'قمح',
  'Pepper': 'فلفل',
  'Apple': 'تفاح',
  'Blueberry': 'توت أزرق',
  'Cherry': 'كرز',
  'Grape': 'عنب',
  'Orange': 'برتقال',
  'Peach': 'خوخ',
  'Raspberry': 'توت العليق',
  'Soybean': 'فول الصويا',
  'Squash': 'قرع',
  'Strawberry': 'فراولة',
  'Early blight': 'اللفحة المبكرة',
  'Late blight': 'اللفحة المتأخرة',
  'Bacterial spot': 'التبقع البكتيري',
  'Powdery mildew': 'البياض الدقيقي',
  'Apple scab': 'جرب التفاح',
  'Black rot': 'العفن الأسود',
  'Cedar apple rust': 'صدأ التفاح',
  'Common rust': 'الصدأ الشائع',
  'Northern Leaf Blight': 'لفحة الأوراق الشمالية',
  'Septoria leaf spot': 'تبقع أوراق السبتوريا',
  'Leaf Mold': 'عفن الأوراق',
  'Spider mites': 'العنكبوت الأحمر',
  'Target Spot': 'التبقع الهدف',
  'Yellow Leaf Curl Virus': 'فيروس تجعد واصفرار الأوراق',
  'Tomato mosaic virus': 'فيروس موزاييك الطماطم',
  'healthy': 'سليم',
};

String translateUiText(String value, bool arabic) {
  if (!arabic) return value;
  final exact = _arabicText[value];
  if (exact != null) return exact;

  final greeting = RegExp(r'^Good morning, (.+)!$').firstMatch(value);
  if (greeting != null) return 'صباح الخير، ${greeting.group(1)}!';
  final error = RegExp(r'^Registration failed: (.+)$').firstMatch(value);
  if (error != null) return 'فشل التسجيل: ${error.group(1)}';

  var result = value;
  for (final entry in _arabicText.entries) {
    if (entry.key.length > 3 && result.contains(entry.key)) {
      result = result.replaceAll(entry.key, entry.value);
    }
  }
  result = result.replaceAll(' · ', ' · ').replaceAll(' ha ', ' هكتار ');
  return result;
}
