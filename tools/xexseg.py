import sys
d=open(sys.argv[1],'rb').read();p=0;n=0
while p<len(d):
    if d[p:p+2]==b'\xff\xff': p+=2
    if p+4>len(d): print('trailing',len(d)-p);break
    s=d[p]|d[p+1]<<8; e=d[p+2]|d[p+3]<<8; p+=4
    L=e-s+1
    print(f'{n:2} off={p:5} ${s:04X}-${e:04X} len={L}', d[p:p+min(L,8)].hex())
    p+=L;n+=1
