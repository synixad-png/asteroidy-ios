using System;
using System.Security.Cryptography;
using Nebulance.IOS;
class T{
 static int Main(){
  var core=new CoreSession(6520);
  core.OpenDiagnostic(20,0,"asset-exact-96");
  Array a=core.BossGalleryAsset(0),b=core.BossGalleryAsset(1);
  byte[] Bytes(Array x){byte[] v=new byte[Buffer.ByteLength(x)];Buffer.BlockCopy(x,0,v,0,v.Length);return v;}
  var x=Bytes(a);var y=Bytes(b);
  string hx=Convert.ToHexString(SHA256.HashData(x)).ToLowerInvariant(),hy=Convert.ToHexString(SHA256.HashData(y)).ToLowerInvariant();
  Console.WriteLine($"mesh={x.Length} {hx}\nindices={y.Length} {hy}");
  return (x.Length==7719396&&y.Length==289620&&hx=="6b12acfc4a24cbb87ecafe3bae07874a5001a0f0a7a64667c6f22a1210ddb0be"&&hy=="8ad1a2abc57807caca2f7a9880b11313e106abc7531b1ecdaccae03111169845")?0:1;
 }
}
