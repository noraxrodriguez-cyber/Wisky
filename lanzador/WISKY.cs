// WISKY.exe: abre "Lanzador Vodka.ps1" (de su misma carpeta) dentro de este proceso, sin consola.
// Asi la ventana del lanzador es de WISKY.exe y se puede anclar a la barra de tareas. Claude, 20/12/2026.
using System;
using System.IO;
using System.Reflection;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("WISKY Fernando")]
[assembly: AssemblyProduct("WISKY Fernando")]
[assembly: AssemblyDescription("Lanzador de WISKY")]
[assembly: AssemblyVersion("0.9.0.0")]

static class Programa
{
    [STAThread]
    static int Main()
    {
        string dir = AppDomain.CurrentDomain.BaseDirectory;
        string ps1 = Path.Combine(dir, "Lanzador Vodka.ps1");
        if (!File.Exists(ps1)) {
            MessageBox.Show("No encuentro " + ps1, "WISKY", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
        Directory.SetCurrentDirectory(dir);
        try {
            InitialSessionState iss = InitialSessionState.CreateDefault();
            using (Runspace rs = RunspaceFactory.CreateRunspace(iss)) {
                rs.ApartmentState = ApartmentState.STA;
                rs.ThreadOptions = PSThreadOptions.UseCurrentThread;
                rs.Open();
                using (PowerShell ps = PowerShell.Create()) {
                    ps.Runspace = rs;
                    ps.AddScript("Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force; & $args[0]").AddArgument(ps1);
                    ps.Invoke();
                    if (ps.Streams.Error.Count > 0) {
                        ErrorRecord e = ps.Streams.Error[0];
                        MessageBox.Show("El lanzador falló:\n\n" + e.ToString() + "\n\n" + e.InvocationInfo.PositionMessage,
                            "WISKY", MessageBoxButtons.OK, MessageBoxIcon.Error);
                        return 2;
                    }
                }
            }
        } catch (Exception ex) {
            MessageBox.Show("El lanzador falló:\n\n" + ex, "WISKY", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 3;
        }
        return 0;
    }
}
