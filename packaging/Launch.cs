using System;
using System.IO;
using System.Windows.Forms;
using System.Reflection;
using System.Diagnostics;
[assembly: AssemblyTitle("Hollowmere")]
[assembly: AssemblyProduct("Hollowmere")]
[assembly: AssemblyVersion(Release.Version+".0.0")]
class Hollowmere {
    [STAThread] static int Main(string[] args) {
        var folder=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"Game");
        bool test=args.Length==1 && args[0]=="--smoke";
        try {
            var exe=Path.Combine(folder,"Hollowmere.exe");
            if(!File.Exists(exe)||!File.Exists(Path.Combine(folder,"Hollowmere.pck"))) throw new IOException("Пошкоджено папку Game. Встанови гру в нову папку.");
            var start=new ProcessStartInfo(exe){ WorkingDirectory=folder,UseShellExecute=false };
            if(test){ start.Arguments="--headless --audio-driver Dummy --quit-after 140 -- smoke";start.CreateNoWindow=true;}
            using(var proc=Process.Start(start)){
                if(test){proc.WaitForExit();return proc.ExitCode;}
            }
            return 0;
        } catch(Exception e){if(!test) MessageBox.Show(e.Message,"Hollowmere");return 1;}
    }
}
