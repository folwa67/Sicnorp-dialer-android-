import re,subprocess,sys
def sh(*a): return subprocess.run(['adb','shell',*a],capture_output=True,text=True).stdout
key=sys.argv[1]; n=int(sys.argv[2]) if len(sys.argv)>2 else 0
sh('rm','-f','/sdcard/u.xml'); sh('uiautomator','dump','/sdcard/u.xml'); s=sh('cat','/sdcard/u.xml')
m=[x for x in re.findall(r'<node [^>]*>',s) if f'text="{key}"' in x or f'content-desc="{key}"' in x]
if len(m)<=n: print('NOT FOUND',key,re.findall(r'text="([^"]+)"',s)[:30]); sys.exit()
b=list(map(int,re.findall(r'\d+',re.search(r'bounds="([^"]*)"',m[n]).group(1))))
sh('input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); print('tapped',key)
