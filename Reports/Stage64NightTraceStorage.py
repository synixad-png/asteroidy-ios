"""Generate the mobile storage adaptation from the exact PC NightTrace source.
Keep all oscillator/effect/filter/PCM math. Only large bus ownership changes."""
def adapt(s):
 def replace(a,b):
  nonlocal s
  assert s.count(a)==1,(a,s.count(a))
  s=s.replace(a,b,1)
 cls=r'''
 // Mobile-only bounded backing, exact IEEE float samples. No truncation,
 // substitute music, changed sample rate, or altered DSP coefficients.
 sealed class MobileMix64:IDisposable {
  const int Block=16384;
  readonly string path;readonly System.IO.FileStream stream;
  readonly byte[] raw=new byte[Block*4];readonly float[] block=new float[Block];
  internal MobileMix64(){
   path=System.IO.Path.Combine(System.IO.Path.GetTempPath(),"np1160-night-"+Guid.NewGuid().ToString("N")+".tmp");
   stream=new System.IO.FileStream(path,System.IO.FileMode.CreateNew,System.IO.FileAccess.ReadWrite,System.IO.FileShare.None,65536,System.IO.FileOptions.DeleteOnClose);
   try{stream.SetLength(2L*N*4);}catch{Dispose();throw;}
  }
  void ReadBlock(int c,int at,int n){
   stream.Position=((long)c*N+at)*4;int pos=0,bytes=n*4;
   while(pos<bytes){int k=stream.Read(raw,pos,bytes-pos);if(k==0)throw new System.IO.EndOfStreamException("NIGHT TRACE mix");pos+=k;}
   Buffer.BlockCopy(raw,0,block,0,bytes);
  }
  void WriteBlock(int c,int at,int n){
   int bytes=n*4;Buffer.BlockCopy(block,0,raw,0,bytes);
   stream.Position=((long)c*N+at)*4;stream.Write(raw,0,bytes);
  }
  internal void SumFrom(float[][] stem){
   for(int c=0;c<2;c++)for(int at=0;at<N;at+=Block){
    int n=Math.Min(Block,N-at);ReadBlock(c,at,n);
    for(int i=0;i<n;i++)block[i]=(float)(block[i]+1.0*stem[c][at+i]);
    WriteBlock(c,at,n);
   }
  }
  internal void AddVoice(float[] voice,double start,double gain,double pan){
   int j=RoundInt(start*R);
   double l=gain*Math.Sqrt((1-pan)/2),r=gain*Math.Sqrt((1+pan)/2);
   for(int c=0;c<2;c++)for(int v=0;v<voice.Length&&j+v<N;v+=Block){
    int n=Math.Min(Block,Math.Min(voice.Length-v,N-j-v));ReadBlock(c,j+v,n);
    double g=c==0?l:r;for(int i=0;i<n;i++)block[i]=(float)(block[i]+voice[v+i]*g);
    WriteBlock(c,j+v,n);
   }
  }
  internal float[][] Load(){
   var x=Bus();for(int c=0;c<2;c++)for(int at=0;at<N;at+=Block){
    int n=Math.Min(Block,N-at);ReadBlock(c,at,n);Buffer.BlockCopy(block,0,x[c],at*4,n*4);
   }return x;
  }
  public void Dispose(){stream.Dispose();if(System.IO.File.Exists(path))System.IO.File.Delete(path);}
 }
'''
 replace('static float[][] Bus(){return new[]{new float[N],new float[N]};}','static float[][] Bus(){return new[]{new float[N],new float[N]};}'+cls)
 replace('void Drums(float[][] x,float[][] snareOut){','void Drums(float[][] x,MobileMix64 snareBus){')
 replace('var room=Bus();var snareBus=Bus();','var room=Bus();')
 replace('Add(snareBus,snares[j],','snareBus.AddVoice(snares[j],')
 replace('Add(snareBus,snares[(b*11)%16],','snareBus.AddVoice(snares[(b*11)%16],')
 replace('Sum(snareOut,snareBus);double[,] et=','} static float[][] FinishSnare64(float[][] snareBus){var snareOut=Bus();Sum(snareOut,snareBus);double[,] et=')
 replace('SnarePlate(snareOut,snareBus);}','SnarePlate(snareOut,snareBus);return snareOut;}')
 replace('float[][] Render(Action<string> progress,Action<string,float[][]> inspect){var mix=Bus();float[][] x,stem;','float[][] Render(Action<string> progress,Action<string,float[][]> inspect){float[][] mix;using(var mixStore=new MobileMix64()){float[][] x,stem;')
 replace('Sum(mix,x);x=null;\n P(progress,"smyczki")','mixStore.SumFrom(x);x=null;GC.Collect();\n P(progress,"smyczki")')
 # Four source stems: identical order and identical floating point addition.
 assert s.count('Sum(mix,stem);x=null;stem=null;')==5
 s=s.replace('Sum(mix,stem);x=null;stem=null;','mixStore.SumFrom(stem);x=null;stem=null;GC.Collect();',4)
 replace('P(progress,"perkusja i plate reverb");x=Bus();stem=Bus();Drums(x,stem);','P(progress,"perkusja i plate reverb");x=Bus();using(var snareStore=new MobileMix64()){Drums(x,snareStore);GC.Collect();')
 replace('Sum(mix,x);Scale(stem,.94);','mixStore.SumFrom(x);x=null;GC.Collect();var snareDry=snareStore.Load();stem=FinishSnare64(snareDry);snareDry=null;GC.Collect();Scale(stem,.94);')
 replace('Sum(mix,stem);x=null;stem=null;\n var l=new HP(27);','mixStore.SumFrom(stem);x=null;stem=null;GC.Collect();}\n mix=mixStore.Load();}\n var l=new HP(27);')
 return s

if __name__=='__main__':
 import sys
 from pathlib import Path
 Path(sys.argv[2]).write_text(adapt(Path(sys.argv[1]).read_text()))
