(() => {
  'use strict';
  const cfg = window.CAIR_CONFIG || {};
  const configured = Boolean(cfg.supabaseUrl && cfg.supabaseAnonKey);
  const client = configured ? window.supabase.createClient(cfg.supabaseUrl, cfg.supabaseAnonKey) : null;
  const $ = (s) => document.querySelector(s);
  const loginView = $('#loginView'), appView = $('#appView'), content = $('#pageContent');
  let profile = null;

  const navigation = [
    ['Workspace','dashboard','Dashboard','⌂'],['Workspace','leads','Leads','◇'],['Workspace','contacts','Contacts','○'],
    ['Workspace','opportunities','Opportunities','◫'],['Workspace','pipeline','Pipeline','⇢'],['Workspace','activities','Activities','◷'],
    ['Relationships','clients','Clients','□'],['Intelligence','reports','Reports','⌁'],['Administration','team','Team','◎'],
    ['Administration','settings','Settings','⚙'],['Super Admin','system','System control','✦','super_admin']
  ];
  const labels = {dashboard:'Dashboard',leads:'Leads',contacts:'Contacts',opportunities:'Opportunities',pipeline:'Pipeline',activities:'Activities',clients:'Clients',reports:'Reports',team:'Team',settings:'Settings',system:'System control'};
  const roleNames = {sales_agent:'Sales Agent',manager:'Manager',admin:'Admin',super_admin:'Super Admin'};

  function setTheme(theme) { document.documentElement.dataset.theme = theme; localStorage.setItem('cair-theme', theme); }
  setTheme(localStorage.getItem('cair-theme') || (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'));
  document.querySelectorAll('[data-theme-toggle]').forEach(b => b.addEventListener('click', () => setTheme(document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark')));
  function notify(message) { const s=$('#status'); s.textContent=message; s.classList.add('show'); setTimeout(()=>s.classList.remove('show'),3000); }

  function buildNav() {
    let group = '';
    $('#mainNav').innerHTML = navigation.filter(n => !n[4] || n[4] === profile.role_code).map(n => {
      const heading = n[0] !== group ? `<div class="nav-group">${(group=n[0])}</div>` : '';
      return `${heading}<button class="nav-item" data-page="${n[1]}"><span class="nav-icon">${n[3]}</span>${n[2]}</button>`;
    }).join('');
    document.querySelectorAll('.nav-item').forEach(b => b.addEventListener('click', () => openPage(b.dataset.page)));
  }
  function shell(page) {
    const title=labels[page] || 'Workspace';
    return `<section class="hero"><div><p class="eyebrow">CAIR foundation</p><h2>${title}</h2><p>This Phase 1 workspace establishes the structure for ${title.toLowerCase()}. Functional workflows will be introduced only in later approved phases.</p></div><span class="badge">Foundation ready</span></section><section class="card placeholder"><div><div class="placeholder-icon">◇</div><h3>${title} workspace</h3><p>Page shell prepared. No out-of-scope module functionality has been added.</p></div></section>`;
  }
  function dashboard() {
    return `<section class="hero"><div><p class="eyebrow">Commercial command centre</p><h2>Good to see you, ${escapeHtml(profile.full_name.split(' ')[0])}.</h2><p>CAIR will connect acquisition, ownership, customer relationships and revenue intelligence in one calm workspace.</p></div><span class="badge">Phase 1</span></section><section class="grid"><article class="card"><h3>My next actions</h3><div class="metric">—</div><p class="metric-label">Available when task workflows launch</p></article><article class="card"><h3>Active opportunities</h3><div class="metric">—</div><p class="metric-label">Available when opportunity workflows launch</p></article><article class="card"><h3>Revenue intelligence</h3><div class="metric">—</div><p class="metric-label">Available when reporting workflows launch</p></article></section>`;
  }
  function openPage(page) {
    document.querySelectorAll('.nav-item').forEach(b=>b.classList.toggle('active',b.dataset.page===page));
    $('#pageTitle').textContent=labels[page]; content.innerHTML=page==='dashboard'?dashboard():shell(page); content.focus();
    location.hash=page; closeNav();
  }
  function escapeHtml(v){const d=document.createElement('div');d.textContent=v;return d.innerHTML}
  function showApp(p) {
    profile=p; loginView.hidden=true; appView.hidden=false; $('#userName').textContent=p.full_name; $('#userRole').textContent=roleNames[p.role_code]||p.role_code;
    $('#roleChip').textContent=roleNames[p.role_code]||p.role_code; $('#avatar').textContent=p.full_name.trim().charAt(0).toUpperCase(); buildNav(); openPage(location.hash.slice(1)||'dashboard');
  }
  function showLogin(){appView.hidden=true;loginView.hidden=false}
  async function loadProfile(user) {
    const {data,error}=await client.from('profiles').select('full_name, roles(code)').eq('id',user.id).single();
    if(error) throw error; return {full_name:data.full_name, role_code:data.roles.code};
  }
  $('#loginForm').addEventListener('submit', async e => {
    e.preventDefault(); if(!client){notify('Supabase configuration is required.');return}
    const button=e.submitter; button.disabled=true; button.textContent='Signing in…';
    const {data,error}=await client.auth.signInWithPassword({email:$('#email').value,password:$('#password').value});
    if(error) notify(error.message); else {try{showApp(await loadProfile(data.user))}catch(err){notify(`Profile error: ${err.message}`)}}
    button.disabled=false; button.textContent='Sign in';
  });
  $('#signOut').addEventListener('click',async()=>{if(client)await client.auth.signOut();showLogin()});
  function openNav(){$('#sidebar').classList.add('open');$('#scrim').hidden=false} function closeNav(){$('#sidebar').classList.remove('open');$('#scrim').hidden=true}
  $('#openNav').addEventListener('click',openNav);$('#closeNav').addEventListener('click',closeNav);$('#scrim').addEventListener('click',closeNav);
  if(!configured) $('#configNote').textContent='Preview ready. Add your Supabase URL and anon key in js/config.js to enable authentication.';
  (async()=>{if(!client)return showLogin();const {data}=await client.auth.getSession();if(data.session){try{showApp(await loadProfile(data.session.user))}catch(e){notify(e.message);showLogin()}}else showLogin()})();
})();
