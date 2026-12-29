import sys
p=sys.argv[1]; s=open(p,encoding='utf-8').read()
if '/*glass*/' in s: print('already patched'); sys.exit(0)
def once(a,b):
    global s
    n=s.count(a)
    if n!=1: sys.exit(f'VS Code changed: expected 1 match, found {n}: {a[:60]}')
    s=s.replace(a,b)
once('let rr=j.invokeFunction(Bc,this.windowState,void 0,on);',
 'let rr=j.invokeFunction(Bc,this.windowState,void 0,on),glass;'
 '/*glass*/if(!e.isSessionsWindow)try{glass=process.getBuiltinModule("fs").readFileSync(Mn.app.getPath("userData")+"/User/glass.css","utf8"),rr.transparent=!0,rr.backgroundColor="#00000000"}catch{}')
once('this._id=this._win.id,this.setWin(this._win,rr)',
 'this._id=this._win.id,glass&&((globalThis.glassWins??=new Set).add(this._id),this._win.webContents.on("dom-ready",()=>{this._win?.webContents.insertCSS(glass,{cssOrigin:"user"}).catch(()=>{})})),this.setWin(this._win,rr)')
once('{r.setBackgroundColor(t.colorInfo.background);break}','{globalThis.glassWins?.has(e)||r.setBackgroundColor(t.colorInfo.background);break}')
open(p,'w',encoding='utf-8').write(s)
