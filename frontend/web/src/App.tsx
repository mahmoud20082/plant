import { useEffect, useMemo, useState } from 'react';
import { Link, NavLink, Route, Routes, useLocation } from 'react-router-dom';
import {
  AlertTriangle, ArrowDownRight, ArrowRight, ArrowUpRight, Bell,
  Bot, Building2, Check, ChevronDown, ChevronLeft, ChevronRight,
  CircleDollarSign, CloudSun, Droplets, FileChartColumn, Gauge, Globe2,
  HelpCircle, Leaf, LogOut, Menu, MoreHorizontal, Plus, Search, Settings, ShieldCheck,
  Sprout, Stethoscope, Tractor, UserRound, Users, Waves, Wheat,
} from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import {
  Area, AreaChart, CartesianGrid, Cell, Line, LineChart, Pie, PieChart, ResponsiveContainer,
  Tooltip, XAxis, YAxis,
} from 'recharts';
import { activity, crops, farms, healthTrend, waterUsage } from './data/demo';

const navGroups: { title: string; items: readonly (readonly [string, string, LucideIcon])[] }[] = [
  { title: 'WORKSPACE', items: [
    ['Overview', '/', Gauge], ['My farms', '/farms', Tractor], ['Crop monitoring', '/crops', Sprout],
    ['Plant scanner', '/scanner', Stethoscope],
  ] as const },
  { title: 'MANAGE', items: [
    ['Smart irrigation', '/irrigation', Droplets], ['Crop history', '/reports', FileChartColumn],
    ['Weather', '/weather', CloudSun], ['Settings', '/settings', Settings],
  ] as const },
];

const translations: Record<string, string> = {
  'Overview': 'نظرة عامة', 'My farms': 'مزارعي', 'Crop monitoring': 'مراقبة المحاصيل',
  'Plant scanner': 'فاحص النباتات', 'Smart irrigation': 'الري الذكي', 'Crop history': 'سجل المحاصيل',
  'Weather': 'الطقس', 'Settings': 'الإعدادات', 'WORKSPACE': 'مساحة العمل', 'MANAGE': 'الإدارة',
  'Welcome back, Farmer!': 'مرحبًا بعودتك، أيها المزارع!',
  'Monitor your farms and make smarter agricultural decisions.': 'تابع مزارعك واتخذ قرارات زراعية أذكى.',
  'Total farms': 'إجمالي المزارع', 'Cultivated area': 'المساحة المزروعة', 'Active crops': 'المحاصيل النشطة',
  'Healthy crops': 'محاصيل سليمة', 'Water used this week': 'استهلاك المياه هذا الأسبوع',
  'Expected production': 'الإنتاج المتوقع', 'Total expenses': 'إجمالي المصروفات',
  'Add new farm': 'إضافة مزرعة', 'Add crop': 'إضافة محصول', 'Scan plant': 'فحص نبات', 'Ask AI assistant': 'اسأل المساعد الذكي',
  'Farm overview': 'نظرة عامة على المزرعة', 'Crop health overview': 'ملخص صحة المحاصيل',
  'Water consumption': 'استهلاك المياه', 'Recent farm activity': 'نشاط المزرعة الأخير',
  'Your farms': 'مزارعك', 'See all': 'عرض الكل', 'Demo data': 'بيانات تجريبية',
};
const tr = (text: string, ar: boolean) => ar ? translations[text] ?? text : text;

function App() {
  const [collapsed, setCollapsed] = useState(false);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [arabic, setArabic] = useState(() => localStorage.getItem('farmmind_web_language') === 'ar');
  const [search, setSearch] = useState('');
  const [noticeOpen, setNoticeOpen] = useState(false);
  const [accountOpen, setAccountOpen] = useState(false);
  const [toast, setToast] = useState('');
  const location = useLocation();
  const pageName = navGroups.flatMap(g => g.items).find(item => item[1] === location.pathname)?.[0] ?? 'Overview';

  useEffect(() => {
    document.documentElement.lang = arabic ? 'ar' : 'en';
    document.documentElement.dir = arabic ? 'rtl' : 'ltr';
    localStorage.setItem('farmmind_web_language', arabic ? 'ar' : 'en');
  }, [arabic]);

  const showToast = (message: string) => {
    setToast(message);
    window.setTimeout(() => setToast(''), 2800);
  };

  const shell = collapsed ? 'app-shell sidebar-collapsed' : 'app-shell';
  return <div className={shell} dir={arabic ? 'rtl' : 'ltr'}>
    <aside className={`sidebar ${mobileOpen ? 'mobile-open' : ''}`}>
      <Link to="/" className="brand" onClick={() => setMobileOpen(false)}>
        <span className="brand-mark"><Sprout size={23}/></span>
        <span className="brand-copy"><b>FarmMind</b><small>FIELD INTELLIGENCE</small></span>
        <span className="brand-status" title="Platform online" />
      </Link>
      <button className="workspace-switch" onClick={() => showToast('Organization switcher is ready for your organization setup.')}>
        <span className="workspace-avatar"><Building2 size={16}/></span>
        <span className="workspace-label"><b>Green Valley Co.</b><small>Farm workspace</small></span>
        <ChevronDown size={15}/>
      </button>
      <nav className="side-nav">
        {navGroups.map(group => <div className="nav-group" key={group.title}>
          <div className="nav-heading">{tr(group.title, arabic)}</div>
          {group.items.map(([label, href, Icon]) => <NavLink key={href} to={href} end={href === '/'} onClick={() => setMobileOpen(false)} className={({isActive}) => `nav-item ${isActive ? 'active' : ''}`} title={collapsed ? tr(label, arabic) : undefined}>
            <Icon size={18}/><span>{tr(label, arabic)}</span>{label === 'Notifications' && <i className="nav-badge">3</i>}
          </NavLink>)}
        </div>)}
      </nav>
      <div className="sidebar-bottom">
        <div className="support-card"><div className="support-icon"><HelpCircle size={17}/></div><div><b>Need a hand?</b><p>Explore the FarmMind guide.</p><button onClick={() => showToast('Help center is coming in the next release.')}>Visit help center <ArrowRight size={13}/></button></div></div>
        <div className="profile-row"><div className="profile-avatar">MH</div><div className="profile-copy"><b>Mahmoud Hany</b><small>Farm administrator</small></div><button className="icon-button profile-more" aria-label="Account menu" onClick={() => setAccountOpen(v => !v)}><MoreHorizontal size={19}/></button>
          {accountOpen && <div className="account-menu"><button onClick={() => showToast('Profile settings will be available with account integration.')}><UserRound size={15}/> My profile</button><button onClick={() => showToast('Sign out is not connected to this prototype.')}><LogOut size={15}/> Sign out</button></div>}
        </div>
      </div>
    </aside>
    {mobileOpen && <button aria-label="Close navigation" className="mobile-scrim" onClick={() => setMobileOpen(false)} />}
    <main className="main-area">
      <header className="topbar">
        <button className="icon-button mobile-menu-button" aria-label="Open navigation" onClick={() => setMobileOpen(true)}><Menu size={21}/></button>
        <button className="icon-button collapse-button" aria-label={collapsed ? 'Expand sidebar' : 'Collapse sidebar'} onClick={() => setCollapsed(v => !v)}>{collapsed ? <ChevronRight size={19}/> : <ChevronLeft size={19}/>}</button>
        <div className="breadcrumbs"><span>Workspace</span><ChevronRight size={14}/><b>{tr(pageName, arabic)}</b></div>
        <div className="topbar-actions">
          <label className="search-box"><Search size={17}/><input value={search} onChange={e => setSearch(e.target.value)} placeholder={arabic ? 'ابحث عن مزرعة أو محصول...' : 'Search farms, crops...'} /><kbd>⌘ K</kbd></label>
          <button className="language-button" onClick={() => setArabic(v => !v)} title="Switch language"><Globe2 size={17}/><span>{arabic ? 'عربي' : 'EN'}</span></button>
          <div className="popover-wrap"><button className={`icon-button notification-button ${noticeOpen ? 'pressed' : ''}`} aria-label="Notifications" onClick={() => setNoticeOpen(v => !v)}><Bell size={19}/><i /></button>
            {noticeOpen && <div className="notification-popover"><div className="popover-title"><b>Notifications</b><button onClick={() => showToast('All notifications marked as read.')}><Check size={14}/> Mark all read</button></div><div className="notice-row"><span className="notice-dot amber"/><div><b>Soil moisture is low</b><small>Sweet corn · Sunrise Fields · 4 hours ago</small></div></div><div className="notice-row"><span className="notice-dot green"/><div><b>Weekly farm summary is ready</b><small>Green Valley Estate · Yesterday</small></div></div><Link to="/notifications" onClick={() => setNoticeOpen(false)}>Open notification center <ArrowRight size={14}/></Link></div>}
          </div>
          <button className="top-profile" onClick={() => setAccountOpen(v => !v)}><span className="profile-avatar small">MH</span><ChevronDown size={15}/></button>
        </div>
      </header>
      <div className="page-content">
        <Routes>
          <Route path="/" element={<ReferenceDashboard search={search} arabic={arabic}/>} />
          <Route path="/legacy-dashboard" element={<Dashboard search={search} arabic={arabic} onAction={showToast}/>} />
          {navGroups.flatMap(g => g.items).filter(i => i[1] !== '/').map(([label, href, Icon]) => <Route key={href} path={href} element={<ModulePage title={tr(label, arabic)} icon={Icon} onAction={showToast}/>} />)}
          <Route path="*" element={<Dashboard search={search} arabic={arabic} onAction={showToast}/>} />
        </Routes>
      </div>
      <footer className="app-footer"><span>© 2026 FarmMind Technologies</span><span><i className="online-dot"/> All systems operational</span><span>Prototype workspace <b>·</b> Demo data</span></footer>
    </main>
    {toast && <div className="toast"><Check size={17}/>{toast}</div>}
  </div>;
}

function Dashboard({search, arabic, onAction}: {search: string; arabic: boolean; onAction: (m: string) => void}) {
  const filteredFarms = useMemo(() => farms.filter(f => `${f.name} ${f.location}`.toLowerCase().includes(search.toLowerCase())), [search]);
  const filteredCrops = useMemo(() => crops.filter(c => `${c.name} ${c.farm}`.toLowerCase().includes(search.toLowerCase())), [search]);
  const actions = [
    {label: 'Add new farm', icon: Plus, style: 'solid', message: 'Farm creation will connect to your account when authentication is enabled.'},
    {label: 'Add crop', icon: Sprout, style: 'soft', message: 'Crop management is the next implementation phase.'},
    {label: 'Scan plant', icon: Stethoscope, style: 'soft', message: 'Plant scanner is available in the mobile app; web scanner comes in Phase 3.'},
  ];
  return <div className="dashboard">
    <section className="welcome-row"><div><div className="eyebrow"><span className="eyebrow-line"/> FARM INTELLIGENCE <span className="demo-pill"><i/> DEMO WORKSPACE</span></div><h1>{tr('Welcome back, Farmer!', arabic)}</h1><p>{tr('Monitor your farms and make smarter agricultural decisions.', arabic)}</p></div><div className="welcome-actions">{actions.map(({label, icon: Icon, style, message}) => <button key={label} className={`action-button ${style}`} onClick={() => onAction(message)}><Icon size={16}/><span>{tr(label, arabic)}</span></button>)}</div></section>
    <div className="demo-banner"><ShieldCheck size={16}/><span><b>Demo data:</b> Dashboard figures and activity below are illustrative examples. No live farm, sensor, or financial account is connected.</span><button onClick={() => onAction('The dashboard is clearly marked as demo data until live integration is configured.')}>About demo data <ArrowRight size={14}/></button></div>
    <section className="kpi-grid">
      <Kpi label="Total farms" value="3" change="1 added this season" icon={Tractor} color="green" trend="up"/>
      <Kpi label="Cultivated area" value="107 ha" change="Across all farms" icon={Wheat} color="olive"/>
      <Kpi label="Active crops" value="7" change="5 crop varieties" icon={Sprout} color="blue" trend="up"/>
      <Kpi label="Healthy crops" value="6" change="1 needs attention" icon={ShieldCheck} color="green"/>
      <Kpi label="Water used this week" value="25.6 m³" change="12% below weekly target" icon={Droplets} color="cyan" trend="down"/>
      <Kpi label="Expected production" value="—" change="Add harvest records to estimate" icon={Wheat} color="amber"/>
      <Kpi label="Total expenses" value="—" change="No financial records connected" icon={CircleDollarSign} color="violet"/>
    </section>
    <section className="dashboard-grid charts-grid">
      <Card className="health-chart" title="Crop health overview" subtitle="Share of crops by status · illustrative 6-month trend" action={<button className="select-button" onClick={() => onAction('Showing the last 6 months')}>Last 6 months <ChevronDown size={14}/></button>} badge="DEMO TREND">
        <div className="chart-legend"><span><i className="legend-dot healthy"/> Healthy</span><span><i className="legend-dot attention"/> Needs attention</span><span><i className="legend-dot critical"/> Critical</span></div>
        <div className="chart-wrap"><ResponsiveContainer width="100%" height="100%"><AreaChart data={healthTrend} margin={{top: 10, right: 10, bottom: 0, left: -18}}><defs><linearGradient id="healthyFill" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stopColor="#15803d" stopOpacity={0.18}/><stop offset="100%" stopColor="#15803d" stopOpacity={0.01}/></linearGradient></defs><CartesianGrid vertical={false} stroke="#edf1ed" strokeDasharray="4 5"/><XAxis dataKey="month" axisLine={false} tickLine={false} tick={{fill:'#7a887d',fontSize:11}} dy={9}/><YAxis domain={[0,100]} axisLine={false} tickLine={false} ticks={[0,25,50,75,100]} tickFormatter={v=>`${v}%`} tick={{fill:'#7a887d',fontSize:11}}/><Tooltip contentStyle={{border:'1px solid #e7ece7',borderRadius:12,boxShadow:'0 10px 24px #122d1b12'}} formatter={(value, name) => [`${value}%`, name === 'healthy' ? 'Healthy' : name === 'attention' ? 'Needs attention' : 'Critical']}/><Area type="monotone" dataKey="healthy" stroke="#15803d" strokeWidth={2.5} fill="url(#healthyFill)"/><Area type="monotone" dataKey="attention" stroke="#e5a72e" strokeWidth={2} fill="transparent"/><Area type="monotone" dataKey="critical" stroke="#e36552" strokeWidth={2} fill="transparent"/></AreaChart></ResponsiveContainer></div>
      </Card>
      <Card className="water-chart" title="Water consumption" subtitle="Daily usage compared with demo target" action={<span className="unit-label">m³ / day</span>} badge="DEMO DATA">
        <div className="chart-summary"><b>25.6 <small>m³</small></b><span className="trend-good"><ArrowDownRight size={15}/>12%</span><small>vs. weekly target</small></div>
        <div className="chart-wrap short"><ResponsiveContainer width="100%" height="100%"><LineChart data={waterUsage} margin={{top: 8, right: 8, bottom: 0, left: -22}}><CartesianGrid vertical={false} stroke="#edf1ed" strokeDasharray="4 5"/><XAxis dataKey="day" axisLine={false} tickLine={false} tick={{fill:'#7a887d',fontSize:10}} dy={8}/><YAxis axisLine={false} tickLine={false} tick={{fill:'#7a887d',fontSize:10}}/><Tooltip contentStyle={{border:'1px solid #e7ece7',borderRadius:12}}/><Line type="monotone" dataKey="target" stroke="#b7c5b9" strokeDasharray="5 4" dot={false} strokeWidth={1.5}/><Line type="monotone" dataKey="water" stroke="#1ca6a4" strokeWidth={2.5} dot={{r:3,fill:'#fff',stroke:'#159a99',strokeWidth:2}}/></LineChart></ResponsiveContainer></div>
      </Card>
    </section>
    <section className="dashboard-grid lower-grid">
      <Card className="farms-card" title="Farm overview" subtitle="Your farm locations and current crop count" action={<Link className="text-link" to="/farms">View all <ArrowRight size={14}/></Link>}>
        <div className="farm-list">{filteredFarms.length ? filteredFarms.map(farm => <div className="farm-row" key={farm.id}><img src={farm.image} alt=""/><div className="farm-info"><b>{farm.name}</b><span><Globe2 size={12}/>{farm.location}</span></div><div className="farm-stat"><b>{farm.area} <small>ha</small></b><span>area</span></div><div className="farm-stat crop-count"><b>{farm.crops}</b><span>crops</span></div><span className="farm-status"><i/>Good</span><button className="icon-button row-more" aria-label={`More about ${farm.name}`} onClick={() => onAction(`Farm details for ${farm.name} are planned for Phase 2.`)}><MoreHorizontal size={18}/></button></div>) : <EmptySearch/>}</div>
      </Card>
      <Card className="weather-card" title="Local weather" subtitle="Giza, Egypt · illustrative conditions" action={<span className="demo-mini">DEMO</span>}>
        <div className="weather-main"><div className="weather-sun"><CloudSun size={36}/></div><div><b>27°</b><span>Partly cloudy</span></div><div className="weather-extra"><span>Feels like <b>29°</b></span><span>Humidity <b>48%</b></span></div></div>
        <div className="weather-divider"/><div className="weather-outlook"><span><Droplets size={15}/> Rain chance <b>10%</b></span><span>Next 5 days <ArrowRight size={14}/></span></div>
        <div className="weather-note"><AlertTriangle size={13}/> Sample weather only. Connect a farm location for live forecast.</div>
      </Card>
      <Card className="crop-health-card" title="Crop health" subtitle="Current monitoring snapshot" action={<Link className="text-link" to="/crops">Manage crops <ArrowRight size={14}/></Link>}>
        <div className="crop-health-layout"><div className="donut"><ResponsiveContainer width="100%" height="100%"><PieChart><Pie data={[{name:'Healthy',value:6},{name:'Attention',value:1}]} dataKey="value" innerRadius="70%" outerRadius="94%" paddingAngle={5} stroke="none">{[0,1].map(i => <Cell key={i} fill={i ? '#e5a72e' : '#188044'}/>)}</Pie><Tooltip/></PieChart></ResponsiveContainer><div className="donut-center"><b>7</b><span>crops</span></div></div><div className="health-key"><div><i className="legend-dot healthy"/><span>Healthy</span><b>6</b></div><div><i className="legend-dot attention"/><span>Needs attention</span><b>1</b></div><div><i className="legend-dot critical"/><span>Critical</span><b>0</b></div></div></div>
        <div className="crop-row-list">{filteredCrops.slice(0,2).map(crop => <div key={crop.id} className="crop-mini-row"><img src={crop.image} alt=""/><div><b>{crop.name}</b><small>{crop.farm}</small></div><span className={`health-tag ${crop.health === 'Healthy' ? 'ok' : 'warn'}`}>{crop.health === 'Healthy' ? 'Healthy' : 'Check'}</span></div>)}</div>
      </Card>
      <Card className="activity-card" title="Recent farm activity" subtitle="Latest recorded events" action={<Link className="text-link" to="/reports">Activity log <ArrowRight size={14}/></Link>}>
        <div className="activity-list">{activity.map((item, i) => <div className="activity-row" key={item.title}><div className={`activity-icon ${item.tone}`}>{item.icon === 'scan' ? <Stethoscope size={15}/> : item.icon === 'water' ? <Droplets size={15}/> : item.icon === 'alert' ? <AlertTriangle size={15}/> : <Leaf size={15}/>}</div><div className="activity-copy"><b>{item.title}</b><span>{item.detail}</span></div><time>{item.time}</time>{i < activity.length - 1 && <i className="activity-line"/>}</div>)}</div>
      </Card>
    </section>
    <section className="bottom-callout"><div className="callout-icon"><Bot size={20}/></div><div><b>Need a clearer picture of your farm?</b><span>FarmMind AI can help summarize crop checks and planning questions.</span></div><button onClick={() => onAction('The FarmMind AI assistant is planned for Phase 5.')}>Ask FarmMind AI <ArrowRight size={15}/></button><span className="callout-decoration"><Sprout size={90}/></span></section>
  </div>;
}

function ReferenceDashboard({search, arabic}: {search: string; arabic: boolean}) {
  const copy = arabic ? {
    title: 'صباح الخير، يا مزارع!', subtitle: 'نظرة سريعة على صحة مزارعك ومحاصيلك.', scan: 'افحص نباتًا', crops: 'عرض المحاصيل',
    farms: 'إجمالي المزارع', farmsSub: '272 فدانًا تحت الإدارة', active: 'المحاصيل النشطة', activeSub: 'في جميع الحقول', healthy: 'محاصيل سليمة', healthySub: '60٪ من المحاصيل', attention: 'تحتاج إلى متابعة', attentionSub: 'يوصى بالمراجعة',
    health: 'ملخص صحة المحاصيل', healthSub: 'حالة المحاصيل خلال آخر 6 أشهر', weather: 'طقس اليوم', soil: 'رطوبة التربة', soilSub: 'هذا الأسبوع مقارنة بهدف 60٪', activity: 'النشاط الأخير', quick: 'إجراءات سريعة', history: 'عرض الكل', irrigation: 'فحص الري',
  } : {
    title: 'Good morning, Farmer!', subtitle: "Here is your farm's health overview.", scan: 'Scan a plant', crops: 'View crops',
    farms: 'Total farms', farmsSub: '272 acres managed', active: 'Active crops', activeSub: 'Across all fields', healthy: 'Healthy crops', healthySub: '60% of crops', attention: 'Need attention', attentionSub: 'Review recommended',
    health: 'Crop health overview', healthSub: 'Share of crops by status, last 6 months', weather: 'Weather today', soil: 'Soil moisture', soilSub: 'This week vs 60% target', activity: 'Recent activity', quick: 'Quick actions', history: 'View all', irrigation: 'Check irrigation',
  };
  const matches = (s: string) => s.toLowerCase().includes(search.toLowerCase());
  const visible = activity.filter(item => matches(`${item.title} ${item.detail}`));
  const moisture = waterUsage.map((row, index) => ({day: row.day, actual: [58, 65, 50, 61, 45, 52, 46][index], target: 60}));
  const statCards = [
    {label: copy.farms, value: '3', detail: copy.farmsSub, icon: Tractor, href: '/farms', color: 'green'},
    {label: copy.active, value: '5', detail: copy.activeSub, icon: Sprout, href: '/crops', color: 'green'},
    {label: copy.healthy, value: '3', detail: copy.healthySub, icon: ShieldCheck, href: '/crops', color: 'green'},
    {label: copy.attention, value: '2', detail: copy.attentionSub, icon: AlertTriangle, href: '/crops', color: 'amber'},
  ];
  return <div className="dashboard ref-dashboard">
    <header className="ref-page-heading"><h2>{arabic ? 'نظرة عامة' : 'Overview'}</h2><p>{arabic ? 'حقولك الزراعية في لمحة سريعة' : 'Your fields, at a glance'}</p></header>
    <section className="ref-hero" style={{backgroundImage: "linear-gradient(90deg,rgba(12,38,22,.76),rgba(12,38,22,.08)),url('/assets/dashboard_fields.jpg')"}}>
      <div><span className="ref-eyebrow">WEDNESDAY · FIELD REPORT</span><h1>{copy.title}</h1><p>{copy.subtitle}</p><div className="ref-hero-actions"><Link to="/scanner" className="ref-primary"><Stethoscope size={16}/>{copy.scan}</Link><Link to="/crops" className="ref-secondary">{copy.crops}<ArrowRight size={15}/></Link></div></div>
    </section>
    <section className="ref-stats">{statCards.map(({label,value,detail,icon:Icon,href,color})=><Link to={href} className="ref-stat" key={label}><span>{label}</span><b>{value}</b><small>{detail}</small><i className={`ref-stat-icon ${color}`}><Icon size={20}/></i></Link>)}</section>
    <section className="ref-grid ref-main-grid">
      <Card className="ref-health" title={copy.health} subtitle={copy.healthSub} action={<Link className="text-link" to="/reports">{copy.history}<ArrowRight size={14}/></Link>}>
        <div className="chart-legend"><span><i className="legend-dot healthy"/> Healthy</span><span><i className="legend-dot attention"/> Attention</span><span><i className="legend-dot critical"/> Critical</span></div>
        <div className="chart-wrap"><ResponsiveContainer width="100%" height="100%"><AreaChart data={healthTrend} margin={{top:10,right:10,bottom:0,left:-18}}><defs><linearGradient id="refHealthy" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stopColor="#15803d" stopOpacity={.2}/><stop offset="100%" stopColor="#15803d" stopOpacity={.02}/></linearGradient></defs><CartesianGrid vertical={false} stroke="#e9efea" strokeDasharray="4 5"/><XAxis dataKey="month" axisLine={false} tickLine={false} tick={{fill:'#6f7d73',fontSize:11}}/><YAxis domain={[0,100]} ticks={[0,25,50,75,100]} tickFormatter={v=>`${v}%`} axisLine={false} tickLine={false} tick={{fill:'#6f7d73',fontSize:11}}/><Tooltip/><Area type="monotone" dataKey="healthy" stroke="#176c39" strokeWidth={2.5} fill="url(#refHealthy)"/><Area type="monotone" dataKey="attention" stroke="#e6a222" strokeWidth={2} fill="transparent"/><Area type="monotone" dataKey="critical" stroke="#e4513c" strokeWidth={2} fill="transparent"/></AreaChart></ResponsiveContainer></div>
      </Card>
      <Card className="ref-weather" title={copy.weather} subtitle="Giza, Egypt" action={<Link className="text-link" to="/weather">Details<ArrowRight size={14}/></Link>}>
        <div className="ref-weather-main"><div className="weather-sun"><CloudSun size={34}/></div><div><b>27°</b><span>Partly cloudy</span></div></div><div className="ref-weather-facts"><span>Feels like <b>29°</b></span><span>Humidity <b>48%</b></span><span>Rain chance <b>10%</b></span></div><small className="ref-demo-note">Sample conditions · connect a farm location for live weather</small>
      </Card>
    </section>
    <section className="ref-grid ref-lower-grid">
      <Card className="ref-moisture" title={copy.soil} subtitle={copy.soilSub} action={<Link className="text-link" to="/irrigation">{copy.irrigation}<ArrowRight size={14}/></Link>}>
        <div className="chart-wrap short"><ResponsiveContainer width="100%" height="100%"><LineChart data={moisture} margin={{top:8,right:8,bottom:0,left:-22}}><CartesianGrid vertical={false} stroke="#e9efea" strokeDasharray="4 5"/><XAxis dataKey="day" axisLine={false} tickLine={false} tick={{fill:'#6f7d73',fontSize:10}}/><YAxis domain={[30,80]} ticks={[30,45,60,80]} axisLine={false} tickLine={false} tick={{fill:'#6f7d73',fontSize:10}}/><Tooltip/><Line type="monotone" dataKey="target" stroke="#829487" strokeDasharray="5 4" dot={false}/><Line type="monotone" dataKey="actual" stroke="#17a7bf" strokeWidth={2.5} dot={{r:3,fill:'#fff',stroke:'#17a7bf',strokeWidth:2}}/></LineChart></ResponsiveContainer></div>
      </Card>
      <Card className="ref-activity" title={copy.activity} subtitle="Latest updates from your fields" action={<Link className="text-link" to="/reports">{copy.history}<ArrowRight size={14}/></Link>}>
        <div className="ref-activity-list">{visible.slice(0,4).map((item,i)=><Link to={item.icon==='water'?'/irrigation':'/reports'} className="ref-activity-row" key={`${item.title}-${i}`}><span className={`activity-icon ${item.tone}`}>{item.icon==='scan'?<Stethoscope size={15}/>:item.icon==='water'?<Droplets size={15}/>:item.icon==='alert'?<AlertTriangle size={15}/>:<Leaf size={15}/>}</span><span><b>{item.title}</b><small>{item.detail}</small></span><time>{item.time}</time></Link>)}</div>
      </Card>
    </section>
    <Card className="ref-quick" title={copy.quick} subtitle="Common tasks"><div className="ref-quick-grid"><Link to="/scanner"><Stethoscope size={17}/><span>{copy.scan}</span><ArrowRight size={14}/></Link><Link to="/farms"><Plus size={17}/><span>Add a farm</span><ArrowRight size={14}/></Link><Link to="/crops"><Sprout size={17}/><span>Add a crop</span><ArrowRight size={14}/></Link><Link to="/irrigation"><Droplets size={17}/><span>{copy.irrigation}</span><ArrowRight size={14}/></Link></div></Card>
    <div className="ref-disclaimer">FarmMind field intelligence <span>·</span> Local preview with sample farm data</div>
  </div>;
}

function Kpi({label, value, change, icon: Icon, color, trend}: {label: string; value: string; change: string; icon: LucideIcon; color: string; trend?: 'up'|'down'}) {
  return <div className="kpi-card"><div className={`kpi-icon ${color}`}><Icon size={18}/></div><div className="kpi-label">{label}</div><div className="kpi-value">{value}</div><div className="kpi-change">{trend && <span className={trend === 'up' ? 'trend-up' : 'trend-good'}>{trend === 'up' ? <ArrowUpRight size={13}/> : <ArrowDownRight size={13}/>}</span>}{change}</div></div>;
}

function Card({title, subtitle, action, badge, className = '', children}: {title: string; subtitle: string; action?: React.ReactNode; badge?: string; className?: string; children: React.ReactNode}) {
  return <section className={`card ${className}`}><div className="card-header"><div><div className="card-title-row"><h2>{title}</h2>{badge && <span className="chart-badge">{badge}</span>}</div><p>{subtitle}</p></div>{action}</div>{children}</section>;
}

function EmptySearch() { return <div className="empty-search"><Search size={18}/>No farms match this search.</div>; }

function ModulePage({title, icon: Icon, onAction}: {title: string; icon: LucideIcon; onAction: (m: string) => void}) {
  const pageContents: Record<string, {subtitle: string; detail: string; cta: string}> = {
    'My Farms': {subtitle:'Manage your growing spaces', detail:'Search and view farm records. Farm creation, editing, and deletion will connect to the Spring Boot API in Phase 2.', cta:'Add farm'},
    'Crop Management': {subtitle:'Monitor active crops and growth stages', detail:'Crop cards and health summaries use clearly labeled prototype examples. Management forms and crop details are coming in Phase 2.', cta:'Add crop'},
    'AI Plant Scanner': {subtitle:'Review plant photos with care', detail:'The mobile app already connects to a local classifier. Web uploads and downloadable scan reports are planned for Phase 3.', cta:'Open scanner'},
    'Nutrient Analysis': {subtitle:'Use evidence before changing soil inputs', detail:'Enter laboratory soil or tissue test results in a future phase. This page will never claim that a leaf image measures soil nutrients.', cta:'Add lab results'},
    'Smart Irrigation': {subtitle:'Plan watering from field conditions', detail:'The mobile MVP records manual soil readings and gives crop-stage guidance. Live weather and farm-linked web controls are planned.', cta:'Record reading'},
    'IoT Monitoring': {subtitle:'Sensor readiness for your fields', detail:'No sensors are connected. Demo sensor cards will be clearly marked, and real readings will appear only after device registration.', cta:'Register sensor'},
    'AI Agricultural Assistant': {subtitle:'Ask grounded questions about your farm', detail:'Assistant responses are not connected yet. The future service will cite available farm records and say when data is missing.', cta:'Start a conversation'},
    'Crop Yield Prediction': {subtitle:'Plan harvest expectations from recorded evidence', detail:'No yield forecast is available without harvest history. Predictions will show a range and confidence only when enough records exist.', cta:'Add harvest record'},
    'Farm Digital Twin': {subtitle:'Explore a location-aware field view', detail:'No real farm boundary or sensor location is connected. This module is prepared for farm coordinates and mapped field boundaries.', cta:'Add field boundary'},
    'Financial Management': {subtitle:'Understand farm expenses and income', detail:'No transactions are connected. Currency and records will be stored consistently when financial tracking is implemented.', cta:'Add transaction'},
    'Reports & Analytics': {subtitle:'Review and export farm performance', detail:'Charts on this page use demo examples only. Filtered production reports and CSV/PDF export will arrive in a later phase.', cta:'Create report'},
    'Notifications': {subtitle:'Keep track of farm reminders and alerts', detail:'In-app crop reminders are supported in the mobile MVP. Device notifications and read/unread alert filters are not connected yet.', cta:'Notification settings'},
    Settings: {subtitle:'Configure your FarmMind workspace', detail:'Language and account controls are shown in the web shell. Organization roles, subscription plans, and usage limits are future SaaS work.', cta:'Workspace settings'},
  };
  const info = pageContents[title] ?? {subtitle:'FarmMind workspace', detail:'This module is planned for a future implementation phase.', cta:'Learn more'};
  return <div className="module-page"><div className="eyebrow"><span className="eyebrow-line"/> FARM INTELLIGENCE</div><div className="module-hero"><div className="module-heading"><span className="module-icon"><Icon size={22}/></span><div><h1>{title}</h1><p>{info.subtitle}</p></div></div><button className="action-button solid" onClick={() => onAction(info.detail)}><Plus size={16}/>{info.cta}</button></div><div className="demo-banner"><ShieldCheck size={16}/><span><b>Prototype status:</b> {info.detail}</span><span className="demo-pill"><i/> DEMO WORKSPACE</span></div><div className="module-grid"><div className="module-card"><span className="module-card-icon"><Icon size={22}/></span><h2>{title}</h2><p>{info.detail}</p><button className="text-link" onClick={() => onAction(info.detail)}>{info.cta} <ArrowRight size={14}/></button></div><div className="module-card muted-card"><div className="illustration"><Sprout size={54}/><Waves size={30}/><CloudSun size={32}/></div><span className="chart-badge">PHASED ROLLOUT</span><h2>Designed to grow with your farm</h2><p>FarmMind keeps connected readings, demonstration data, and unavailable predictions clearly separated so decisions stay grounded.</p><div className="module-trust"><span><ShieldCheck size={14}/>Farm data stays private</span><span><Users size={14}/>Built for growing teams</span></div></div></div></div>;
}

export default App;
