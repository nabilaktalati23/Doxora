import hashlib, struct, sys
PAD=bytes.fromhex("28BF4E5E4E758A4164004E56FFFA01082E2E00B6D0683E802F0CA9FE6453697A")
def rc4(key,data):
    S=list(range(256)); j=0
    for i in range(256):
        j=(j+S[i]+key[i%len(key)])&255; S[i],S[j]=S[j],S[i]
    i=j=0; out=bytearray()
    for b in data:
        i=(i+1)&255; j=(j+S[i])&255; S[i],S[j]=S[j],S[i]; out.append(b^S[(S[i]+S[j])&255])
    return bytes(out)
def pad(p): return (p.encode('latin1')+PAD)[:32]
user_pw, owner_pw = sys.argv[2], sys.argv[3]
P=-4  # allow all
fid=hashlib.md5(b"doxora-test-id").digest()
# O
h=hashlib.md5(pad(owner_pw)).digest()
for _ in range(50): h=hashlib.md5(h).digest()
k=h[:16]; O=rc4(k,pad(user_pw))
for i in range(1,20): O=rc4(bytes(b^i for b in k),O)
# key
h=hashlib.md5(pad(user_pw)+O+struct.pack('<i',P)+fid).digest()
for _ in range(50): h=hashlib.md5(h[:16]).digest()
key=h[:16]
# U
u=hashlib.md5(PAD+fid).digest(); u=rc4(key,u)
for i in range(1,20): u=rc4(bytes(b^i for b in key),u)
U=u+b'\x00'*16
def okey(n): return hashlib.md5(key+struct.pack('<I',n)[:3]+b'\x00\x00').digest()[:16]
pages=3
objs={}
objs[1]=b"<< /Type /Catalog /Pages 2 0 R >>"
kids=" ".join(f"{3+i} 0 R" for i in range(pages))
objs[2]=f"<< /Type /Pages /Kids [{kids}] /Count {pages} >>".encode()
fontn=3+2*pages
for i in range(pages):
    objs[3+i]=f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents {3+pages+i} 0 R /Resources << /Font << /F1 {fontn} 0 R >> >> >>".encode()
for i in range(pages):
    txt=f"BT /F1 28 Tf 72 700 Td (Doxora protected test - page {i+1} of {pages}) Tj ET".encode()
    n=3+pages+i; enc=rc4(okey(n),txt)
    objs[n]=b"<< /Length %d >>\nstream\n"%len(enc)+enc+b"\nendstream"
objs[fontn]=b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
encn=fontn+1
objs[encn]=b"<< /Filter /Standard /V 2 /R 3 /Length 128 /P %d /O <%s> /U <%s> >>"%(P,O.hex().encode(),U.hex().encode())
out=bytearray(b"%PDF-1.6\n"); offs={}
for n in sorted(objs):
    offs[n]=len(out); out+=b"%d 0 obj\n"%n+objs[n]+b"\nendobj\n"
x=len(out); N=max(objs)+1
out+=b"xref\n0 %d\n0000000000 65535 f \n"%N
for n in range(1,N): out+=b"%010d 00000 n \n"%offs[n]
out+=b"trailer\n<< /Size %d /Root 1 0 R /Encrypt %d 0 R /ID [<%s> <%s>] >>\nstartxref\n%d\n%%%%EOF\n"%(N,encn,fid.hex().encode(),fid.hex().encode(),x)
open(sys.argv[1],'wb').write(out); print(len(out))
