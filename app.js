(function(){
var BT=String.fromCharCode(96),FN=BT+BT+BT;
var T=window.MT_TRACKS||[];
var app=document.getElementById('app'),rp=document.getElementById('rp'),P=[],byId={},MD={},DONE={},NF='All';
try{DONE=JSON.parse(localStorage.getItem('mt-done')||'{}')}catch(e){}
function save(){try{localStorage.setItem('mt-done',JSON.stringify(DONE))}catch(e){}}
function esc(s){return String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;')}
function slug(t){return String(t).toLowerCase().replace(/[^a-z0-9]+/g,'-').replace(/^-+|-+$/g,'')}
function lid(x){return x[1]||slug(x[0])}
var SV='<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">';
var IC={fabric:SV+'<path d="M12 3l9 5-9 5-9-5 9-5z"/><path d="M3 12l9 5 9-5"/><path d="M3 16l9 5 9-5"/></svg>',powerbi:SV+'<path d="M5 20V11"/><path d="M11 20V4"/><path d="M17 20v-6"/><path d="M3 20h18"/></svg>',interview:SV+'<path d="M21 12a8 8 0 0 1-11.6 7.1L4 20l1-4.6A8 8 0 1 1 21 12z"/><path d="M9.5 10a2.5 2.5 0 1 1 3.5 2.3c-.7.4-1 .9-1 1.7"/><path d="M12 17h.01"/></svg>'};
function inl(s){s=esc(s);s=s.replace(/\*\*([^*]+)\*\*/g,'<strong>$1</strong>');s=s.replace(new RegExp(BT+'([^'+BT+']+)'+BT,'g'),'<code>$1</code>');s=s.replace(/\[([^\]]+)\]\(((?:https?:|#\/)[^)\s]+)\)/g,function(m,a,b){return '<a href="'+b+'"'+(b.charAt(0)==='#'?'':' rel="noopener" target="_blank"')+'>'+a+'</a>'});return s}
function cells(r){return r.replace(/^\s*\|/,'').replace(/\|\s*$/,'').split('|').map(function(c){return c.trim()})}
function md(b){var out=[],toc=[],L=b.replace(/\r/g,'').split('\n'),i=0,p=[],ul=null,code=null,lang='',l,j,m;
function fp(){if(p.length){out.push('<p>'+inl(p.join(' '))+'</p>');p=[]}}
function fl(){if(ul){out.push('</'+ul+'>');ul=null}}
while(i<L.length){l=L[i];
if(code!==null){if(l.indexOf(FN)===0){out.push('<div class="cb"><span class="lg">'+esc(lang||'code')+'</span><button class="cp" type="button">Copy</button><pre><code>'+esc(code.join('\n'))+'</code></pre></div>');code=null}else code.push(l);i++;continue}
if(l.indexOf(FN)===0){fp();fl();code=[];lang=l.slice(3).trim();i++;continue}
if(/^\?\?\?\s+/.test(l)){fp();fl();var q=l.replace(/^\?\?\?\s+/,''),inn=[];i++;while(i<L.length&&L[i].trim()!=='???'){inn.push(L[i]);i++}i++;out.push('<details class="qa"><summary>'+inl(q)+'</summary><div>'+md(inn.join('\n')).html+'</div></details>');continue}
if(/^\|/.test(l)&&i+1<L.length&&/^\s*\|?[\s:|-]+\|?\s*$/.test(L[i+1])&&L[i+1].indexOf('-')>-1){fp();fl();var hd=cells(l),rows=[];i+=2;while(i<L.length&&/^\s*\|/.test(L[i])){rows.push(cells(L[i]));i++}
out.push('<div class="tw"><table><thead><tr>'+hd.map(function(c){return '<th>'+inl(c)+'</th>'}).join('')+'</tr></thead><tbody>'+rows.map(function(r){return '<tr>'+r.map(function(c){return '<td>'+inl(c)+'</td>'}).join('')+'</tr>'}).join('')+'</tbody></table></div>');continue}
if(/^>\s?/.test(l)){fp();fl();var qb=[];while(i<L.length&&/^>\s?/.test(L[i])){qb.push(L[i].replace(/^>\s?/,''));i++}var ty='Note';m=qb[0].match(/^(Note|Tip|Warning|Important|Interview):\s*/i);if(m){ty=m[1].charAt(0).toUpperCase()+m[1].slice(1).toLowerCase();qb[0]=qb[0].slice(m[0].length)}
out.push('<div class="callout c-'+ty.toLowerCase()+'"><b>'+ty+'</b>'+md(qb.join('\n')).html+'</div>');continue}
m=l.match(/^!\[([^\]]*)\]\(([^)\s]+)\)\s*$/);if(m){fp();fl();out.push('<figure><img src="'+esc(m[2])+'" alt="'+esc(m[1])+'" loading="lazy" onerror="this.parentNode.style.display=\'none\'"><figcaption>'+inl(m[1])+'</figcaption></figure>');i++;continue}
if(/^###\s/.test(l)){fp();fl();var t3=l.slice(4);out.push('<h3 id="'+slug(t3)+'">'+inl(t3)+'</h3>');i++;continue}
if(/^##\s/.test(l)){fp();fl();var t2=l.slice(3);toc.push({id:slug(t2),t:t2});out.push('<h2 id="'+slug(t2)+'">'+inl(t2)+'</h2>');i++;continue}
if(/^[-*]\s/.test(l)){fp();if(ul!=='ul'){fl();out.push('<ul>');ul='ul'}out.push('<li>'+inl(l.slice(2))+'</li>');i++;continue}
if(/^\d+\.\s/.test(l)){fp();if(ul!=='ol'){fl();out.push('<ol start="'+parseInt(l,10)+'">');ul='ol'}out.push('<li>'+inl(l.replace(/^\d+\.\s/,''))+'</li>');i++;continue}
if(!l.trim()){fp();fl();i++;continue}
fl();p.push(l);i++}
fp();fl();return{html:out.join(''),toc:toc}}
var MO=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
function fd(d){var a=String(d||'').split('-');return a.length==3?(+a[2])+' '+MO[a[1]-1]+' '+a[0]:''}
function ready(x){return !!MD[lid(x)]}
function counts(tr){var tot=0,rd=0,dn=0;tr.s.forEach(function(s){s.l.forEach(function(x){tot++;if(ready(x)){rd++;if(DONE[lid(x)])dn++}})});return{tot:tot,rd:rd,dn:dn}}
function all(){var r=[];T.forEach(function(tr){tr.s.forEach(function(s){s.l.forEach(function(x){var id=lid(x);if(MD[id])r.push({id:id,title:MD[id].meta.title||x[0],tag:MD[id].meta.tag||tr.name,date:MD[id].meta.date||'',summary:MD[id].meta.summary||''})})})});r.sort(function(a,b){return a.date<b.date?1:a.date>b.date?-1:0});return r}
function find(id){var r=null;T.forEach(function(tr){tr.s.forEach(function(s,si){s.l.forEach(function(x,li){if(!r&&lid(x)===id)r={tr:tr,s:s,si:si,li:li,title:x[0]}})})});return r}
function row(e){return '<a class="row" href="#/post/'+e.id+'"><span class="meta">'+esc(e.tag)+(e.date?' &middot; '+fd(e.date):'')+'</span><h3>'+esc(e.title)+'</h3>'+(e.summary?'<p>'+esc(e.summary)+'</p>':'')+'</a>'}
function home(){var secs=0,tot=0,rd=0;T.forEach(function(tr){var c=counts(tr);secs+=tr.s.length;tot+=c.tot;rd+=c.rd});
var h='<section class="hero"><div class="hero-in"><span class="kick2">Microsoft Fabric &middot; Power BI &middot; Interview practice</span><h1>Learn Microsoft Fabric and <span class="sc">Power BI</span></h1><p class="sub">Structured learning paths for data engineers and analytics engineers. Start at the foundations, work through to production, then practise with interview scenarios.</p><div class="cta"><a class="btn w" href="#/fabric">Start with Fabric</a><a class="btn g" href="#/powerbi">Start with Power BI</a></div></div></section>';
h+='<div class="wrap"><div class="stats"><div class="stat"><b>'+T.length+'</b><span>Tracks</span></div><div class="stat"><b>'+secs+'</b><span>Sections</span></div><div class="stat"><b>'+tot+'</b><span>Lessons planned</span></div><div class="stat"><b>'+rd+'</b><span>Lessons published</span></div></div>';
h+='<div class="sect"><h2>Learning paths</h2><p class="sub2">Pick a path and work through the sections in order, or jump to the section you need.</p><div class="tracks">';
T.forEach(function(tr){var c=counts(tr);h+='<a class="tcard" href="#/'+tr.id+'">'+(IC[tr.id]||'')+'<span class="kick">'+esc(tr.kick)+'</span><h3>'+esc(tr.name)+'</h3><p>'+esc(tr.blurb)+'</p><p><span class="chip">'+tr.s.length+' sections</span> <span class="chip">'+c.tot+' lessons</span> <span class="chip c">'+esc(tr.certs)+'</span></p><span class="go">Open the path &rarr;</span></a>'});
h+='</div></div><div class="sect"><h2>How it works</h2><p class="sub2">Simple on purpose.</p><div class="how"><div><i>1</i><h3>Pick a path</h3><p>Choose Microsoft Fabric or Power BI. Each path runs from beginner to advanced.</p></div><div><i>2</i><h3>Work through the sections</h3><p>Lessons come from real data engineering and analytics engineering work, not just feature tours.</p></div><div><i>3</i><h3>Practise and track progress</h3><p>Mark lessons complete as you go, then test yourself with interview scenarios.</p></div></div></div>';
var lat=all().slice(0,4);
if(lat.length){h+='<div class="sect"><h2>Latest lessons</h2><p class="sub2">Newly published.</p><div class="list">'+lat.map(row).join('')+'</div></div>'}
return h+'<div class="cta2"><div><h2>Ready to start learning?</h2><p>Choose a path and begin with the foundations.</p></div><div class="cta"><a class="btn w" href="#/fabric">Microsoft Fabric</a><a class="btn g" href="#/powerbi">Power BI</a></div></div></div>'}
function track(tr){var c=counts(tr);var h='<section class="tband"><div class="in"><p class="crumb"><a href="#/">Home</a> / '+esc(tr.name)+'</p><h1>'+esc(tr.name)+'</h1><p class="lead">'+esc(tr.blurb)+'</p><p class="meta">'+tr.s.length+' sections &middot; '+c.rd+' of '+c.tot+' lessons published'+(c.dn?' &middot; '+c.dn+' completed':'')+' &middot; '+esc(tr.certs)+'</p></div></section><div class="wrap secs">';
tr.s.forEach(function(s,i){h+='<article class="sec"><div class="num">'+(i+1)+'</div><div><h2>'+esc(s.t)+'</h2><p class="d">'+esc(s.d)+'</p><span class="chip">'+esc(s.lv)+'</span> '+(s.c?'<span class="chip c">'+esc(s.c)+'</span>':'')+'<ol class="ls">';
s.l.forEach(function(x){var id=lid(x);h+=ready(x)?'<li><a href="#/post/'+id+'">'+(DONE[id]?'<span class="ck">&#10003;</span>':'')+esc(x[0])+'</a></li>':'<li class="soon"><span>'+esc(x[0])+'</span><em>Coming soon</em></li>'});
h+='</ol></div></article>'});return h+'</div>'}
function lesson(id){var d=MD[id],f=find(id);if(!d)return '<section class="wrap pg"><h1>Coming soon</h1><p class="lead">This lesson has not been published yet.</p><p><a class="btn pri" href="#/">Back to home</a></p></section>';
var r=md(d.body),title=d.meta.title||(f?f.title:id),mins=Math.max(1,Math.round(d.body.split(/\s+/).length/200));
var h='<div class="lesson"><article class="art-main"><p class="crumb"><a href="#/">Home</a> / '+(f?'<a href="#/'+f.tr.id+'">'+esc(f.tr.name)+'</a> / '+esc(f.s.t):'<a href="#/notes">Notes</a>')+'</p><span class="chip">'+esc(d.meta.tag||(f&&f.tr.name)||'Notes')+'</span> <span class="meta">'+(d.meta.date?fd(d.meta.date)+' &middot; ':'')+mins+' min read</span><h1>'+esc(title)+'</h1>'+(d.meta.summary?'<p class="lead">'+esc(d.meta.summary)+'</p>':'')+r.html;
h+='<div class="done">'+(f?'<button class="btn" id="mark" type="button">'+(DONE[id]?'&#10003; Completed (undo)':'Mark as complete')+'</button>':'')+'<a class="btn" href="#/'+(f?f.tr.id:'notes')+'">'+(f?'Back to the path':'All notes')+'</a></div>';
if(f){var q=[];f.tr.s.forEach(function(s){s.l.forEach(function(x){if(ready(x))q.push({id:lid(x),t:(MD[lid(x)].meta.title||x[0])})})});var k=-1;q.forEach(function(e,n){if(e.id===id)k=n});
h+='<div class="pager">'+(k>0?'<a href="#/post/'+q[k-1].id+'"><small>&larr; Previous</small>'+esc(q[k-1].t)+'</a>':'')+(k>=0&&k<q.length-1?'<a class="nx" href="#/post/'+q[k+1].id+'"><small>Next &rarr;</small>'+esc(q[k+1].t)+'</a>':'')+'</div>'}
h+='</article>';
if(r.toc.length>1)h+='<aside class="toc"><b>In this lesson</b>'+r.toc.map(function(x){return '<a data-t="'+x.id+'">'+esc(x.t)+'</a>'}).join('')+'</aside>';
return h+'</div>'}
function notes(){var a=all(),tags=['All'];a.forEach(function(e){if(tags.indexOf(e.tag)<0)tags.push(e.tag)});
var h='<section class="wrap pg"><p class="crumb"><a href="#/">Home</a> / Notes</p><h1>Notes</h1><p class="lead">Every published lesson and article, newest first.</p><div class="fchips">'+tags.map(function(t){return '<button class="chip" type="button" data-f="'+esc(t)+'" aria-pressed="'+(t===NF)+'">'+esc(t)+'</button>'}).join('')+'</div><div class="list">';
a.filter(function(e){return NF==='All'||e.tag===NF}).forEach(function(e){h+=row(e)});return h+'</div></section>'}
function about(){var chips=['Microsoft Fabric','Azure Data Factory','Databricks and PySpark','Snowflake','dbt','Apache Airflow','Power BI','SQL and Python','Lakehouse architecture','Data warehousing','Data modeling','Performance tuning'].map(function(x){return '<span class="chip" style="cursor:default">'+x+'</span>'}).join('');
var ctr=[['India','Where it started: reporting, BI and ETL'],['South Africa','Enterprise data and analytics delivery'],['Dubai, UAE','Cloud data engineering on Azure'],['Singapore','Today: modern data platforms on Fabric and Databricks']].map(function(c){return '<div class="card" style="padding:16px 18px"><b>'+c[0]+'</b><div style="color:var(--muted);font-size:14px;margin-top:4px">'+c[1]+'</div></div>'}).join('');
return '<section class="art ab"><p class="crumb"><a href="#/">Home</a> / About</p><div style="display:flex;gap:24px;align-items:center;flex-wrap:wrap;margin:8px 0 20px"><img src="img/anil.jpg" alt="Anil, founder of Maktra Tech" width="132" height="132" style="border-radius:50%;object-fit:cover;box-shadow:var(--sh);background:#e8ebff" onerror="this.style.display=\'none\'"><div><h1 style="margin:0 0 6px">Hi, I am Anil</h1><p style="margin:0;color:var(--muted);font-size:17px">Senior Data Engineer and the person behind Maktra Tech. Singapore.</p></div></div>'
+'<p>I have spent more than ten years building data platforms and analytics for healthcare, banking, insurance and logistics teams. Maktra Tech is where I write down what I have learned about Microsoft Fabric, Power BI and modern data engineering, so you can learn it faster than I did.</p>'
+'<h2>Where I have worked</h2><div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:12px;margin:12px 0 22px">'+ctr+'</div>'
+'<h2>What I work with</h2><div class="fchips" style="margin:12px 0 22px">'+chips+'</div>'
+'<h2>What you will find here</h2><p>Learning paths for <a href="#/fabric">Microsoft Fabric</a> and <a href="#/powerbi">Power BI</a>, written in plain language with real-project examples, plus <a href="#/interview">interview practice</a> scenarios. Lessons are published regularly; sections marked coming soon are planned.</p></section>'}
function route(keep){var h=location.hash.replace(/^#\/?/,''),t='Maktra Tech | Learn Microsoft Fabric and Power BI (maktratech.com)',html,id=null,y=window.pageYOffset;
if(/^post[-\/]/.test(h)){id=h.replace(/^post[-\/]/,'');html=lesson(id);if(MD[id])t=(MD[id].meta.title||(find(id)||{}).title||id)+' | Maktra Tech'}
else{var tr=T.filter(function(x){return x.id===h})[0];if(tr){html=track(tr);t=tr.name+' | Maktra Tech'}else if(h==='notes'||h==='posts'){html=notes();t='Notes | Maktra Tech'}else if(h==='about'){html=about();t='About | Maktra Tech'}else html=home()}
app.innerHTML=html;document.title=t;window.scrollTo(0,keep===true?y:0);
Array.prototype.forEach.call(document.querySelectorAll('.nav a'),function(a){a.className=(a.getAttribute('data-r')===h)?'on':''});
var m=document.getElementById('mark');if(m)m.onclick=function(){if(DONE[id])delete DONE[id];else DONE[id]=1;save();route(true)}}
window.addEventListener('hashchange',function(){route()});
window.addEventListener('scroll',function(){var d=document.documentElement,mx=d.scrollHeight-d.clientHeight;rp.style.width=(mx>0&&/^#\/?post/.test(location.hash)?Math.min(100,d.scrollTop/mx*100):0)+'%'});
document.addEventListener('click',function(e){var a=e.target.closest&&e.target.closest('[data-t]');if(a){var el=document.getElementById(a.getAttribute('data-t'));if(el)el.scrollIntoView({behavior:'smooth',block:'start'});return}
var c=e.target.closest&&e.target.closest('.cp');if(c){var cd=c.parentNode.querySelector('code');try{navigator.clipboard.writeText(cd.innerText);c.textContent='Copied';setTimeout(function(){c.textContent='Copy'},1500)}catch(x){}return}
var f=e.target.closest&&e.target.closest('[data-f]');if(f){NF=f.getAttribute('data-f');route(true)}});
function parse(t){var m=t.match(/^---\r?\n([\s\S]*?)\r?\n---\r?\n?([\s\S]*)$/),meta={},body=t;if(m){m[1].split(/\r?\n/).forEach(function(l){var k=l.indexOf(':');if(k>0)meta[l.slice(0,k).trim()]=l.slice(k+1).trim()});body=m[2]}return{meta:meta,body:body}}
function load(id){return fetch('lessons/'+id+'.md',{cache:'no-cache'}).then(function(r){if(!r.ok)throw 0;return r.text()}).then(function(t){MD[id]=parse(t)}).catch(function(){})}
fetch('posts.html').then(function(r){return r.text()}).then(function(t){var m=t.match(/<script type="application\/json" id="posts-data">([\s\S]*?)<\/script>/);P=JSON.parse(m[1]).posts;P.forEach(function(p){byId[p.id]=p;MD[p.id]={meta:{title:p.title,tag:p.tag,date:p.date,summary:p.summary},body:p.body}})}).catch(function(){}).then(function(){
var ids=[];T.forEach(function(tr){tr.s.forEach(function(s){s.l.forEach(function(x){var id=lid(x);if(!MD[id]&&ids.indexOf(id)<0)ids.push(id)})})});
return Promise.all(ids.map(load))}).then(function(){route()});
})();
