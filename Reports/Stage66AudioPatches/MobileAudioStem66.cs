using System; namespace Asteroidy{
 internal sealed class MobileAudioStem66:IDisposable {
  const int Block=16384;
  readonly string path;readonly System.IO.FileStream stream;
  readonly byte[] bytes=new byte[Block*4];readonly float[][] cache={new float[Block],new float[Block]};
  int current=-1;bool dirty;readonly int frames;
  public MobileAudioStem66(float[][] source){
   frames=source[0].Length;if(source[1].Length!=frames)throw new ArgumentException("stereo stem");
   path=System.IO.Path.Combine(System.IO.Path.GetTempPath(),"np1160-stem66-"+Guid.NewGuid().ToString("N")+".tmp");
   stream=new System.IO.FileStream(path,System.IO.FileMode.CreateNew,System.IO.FileAccess.ReadWrite,System.IO.FileShare.None,65536,System.IO.FileOptions.DeleteOnClose);
   try{for(int at=0;at<frames;at+=Block){int count=Math.Min(Block,frames-at);
    for(int c=0;c<2;c++){Buffer.BlockCopy(source[c],at*4,bytes,0,count*4);stream.Write(bytes,0,count*4);}
   }stream.Flush();}catch{Dispose();throw;}
  }
  public MobileAudioStem66(int count){
   if(count<=0)throw new ArgumentOutOfRangeException("count");frames=count;
   path=System.IO.Path.Combine(System.IO.Path.GetTempPath(),"np1160-stem66-"+Guid.NewGuid().ToString("N")+".tmp");
   stream=new System.IO.FileStream(path,System.IO.FileMode.CreateNew,System.IO.FileAccess.ReadWrite,System.IO.FileShare.None,65536,System.IO.FileOptions.DeleteOnClose);
   try{stream.SetLength((long)frames*8);}catch{Dispose();throw;}
  }
  void FlushBlock(){if(!dirty)return;int at=current*Block,count=Math.Min(Block,frames-at);stream.Position=(long)at*8;for(int c=0;c<2;c++){Buffer.BlockCopy(cache[c],0,bytes,0,count*4);stream.Write(bytes,0,count*4);}dirty=false;}
  void Select(int frame){int block=frame/Block;if(block==current)return;FlushBlock();int at=block*Block,count=Math.Min(Block,frames-at);stream.Position=(long)at*8;
   for(int c=0;c<2;c++){int n=0;while(n<count*4){int k=stream.Read(bytes,n,count*4-n);if(k==0)throw new System.IO.EndOfStreamException("stem");n+=k;}Buffer.BlockCopy(bytes,0,cache[c],0,count*4);}current=block;
  }
  public void Add(int frame,float left,float right){Select(frame);int offset=frame%Block;cache[0][offset]+=left;cache[1][offset]+=right;dirty=true;}
  public float Read(int channel,int frame){Select(frame);return cache[channel][frame%Block];}
  public float[][] Load(){var outp=new[]{new float[frames],new float[frames]};for(int c=0;c<2;c++)for(int i=0;i<frames;i++)outp[c][i]=Read(c,i);return outp;}
  public void Dispose(){stream.Dispose();try{if(System.IO.File.Exists(path))System.IO.File.Delete(path);}catch{}}
 }

}