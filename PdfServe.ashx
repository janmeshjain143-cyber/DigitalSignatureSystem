<%@ WebHandler Language="C#" Class="DigitalSignatureSystem.PdfServe" %>

// File: PdfServe.ashx
// Serves uploaded PDF file to the browser for PDF.js preview
// This avoids IIS Express static file serving permission issues

using System;
using System.IO;
using System.Web;
using System.Configuration;

namespace DigitalSignatureSystem
{
    public class PdfServe : IHttpHandler
    {
        public void ProcessRequest(HttpContext context)
        {
            string fileName = context.Request.QueryString["file"];

            // Security: prevent directory traversal attacks
            if (string.IsNullOrEmpty(fileName) ||
                fileName.Contains("..") ||
                fileName.Contains("/") ||
                fileName.Contains("\\"))
            {
                context.Response.StatusCode = 400;
                context.Response.Write("Invalid file name.");
                return;
            }

            // Only allow .pdf files
            if (!fileName.ToLower().EndsWith(".pdf"))
            {
                context.Response.StatusCode = 400;
                context.Response.Write("Only PDF files allowed.");
                return;
            }

            // Build full path to Uploads folder
            string uploadFolder = context.Server.MapPath(
                ConfigurationManager.AppSettings["UploadFolder"] ?? "~/Uploads/");
            string filePath = Path.Combine(uploadFolder, fileName);

            if (!File.Exists(filePath))
            {
                context.Response.StatusCode = 404;
                context.Response.Write("File not found: " + fileName);
                return;
            }

            // Serve the PDF
            context.Response.Clear();
            context.Response.ContentType = "application/pdf";
            context.Response.AddHeader("Content-Disposition", "inline; filename=\"" + fileName + "\"");
            context.Response.AddHeader("Content-Length", new FileInfo(filePath).Length.ToString());
            // Allow PDF.js (running in same origin) to read the file
            context.Response.AddHeader("Access-Control-Allow-Origin", "*");
            context.Response.Cache.SetCacheability(HttpCacheability.NoCache);

            context.Response.TransmitFile(filePath);
            context.Response.Flush();
        }

        public bool IsReusable
        {
            get { return false; }
        }
    }
}
