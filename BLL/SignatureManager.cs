// File: BLL/SignatureManager.cs — C# 5 compatible

using System;
using System.IO;
using System.Web;
using System.Collections.Generic;
using System.Configuration;
using DigitalSignatureSystem.DAL;
using iTextSharp.text.pdf;

namespace DigitalSignatureSystem.BLL
{
    public class SignatureManager
    {
        private readonly DatabaseHelper _db;
        private readonly int _maxSigs;

        public SignatureManager()
        {
            _db = new DatabaseHelper();
            _maxSigs = int.Parse(ConfigurationManager.AppSettings["MaxSignaturesPerPage"] ?? "4");
        }

        public static readonly string[] Vendors = { "Vendor1", "Vendor2", "Vendor3", "ZMCL" };

        // ── Upload PDF ───────────────────────────────────────────
        public UploadResult UploadPDF(HttpPostedFile file)
        {
            if (file == null || file.ContentLength == 0)
                return FailUpload("No file selected.");

            string ext = Path.GetExtension(file.FileName);
            if (!ext.Equals(".pdf", StringComparison.OrdinalIgnoreCase))
                return FailUpload("Only PDF files allowed.");

            if (file.ContentLength > 50 * 1024 * 1024)
                return FailUpload("File too large. Max 50MB.");

            string folder = HttpContext.Current.Server.MapPath(
                ConfigurationManager.AppSettings["UploadFolder"] ?? "~/Uploads/");

            if (!Directory.Exists(folder))
                Directory.CreateDirectory(folder);

            string safeName = DateTime.Now.Ticks + "_" +
                Path.GetFileNameWithoutExtension(file.FileName).Replace(" ", "_") + ".pdf";
            string filePath = Path.Combine(folder, safeName);
            file.SaveAs(filePath);

            int pages = GetPageCount(filePath);
            int docId = _db.SaveDocument(file.FileName, filePath, pages);

            var r = new UploadResult();
            r.Success = true;
            r.DocumentID = docId;
            r.PDFName = file.FileName;
            r.SavedFileName = safeName;
            r.TotalPages = pages;
            r.Message = string.Format("Upload successful! Pages: {0}", pages);
            return r;
        }

        private int GetPageCount(string path)
        {
            try { using (var reader = new PdfReader(path)) return reader.NumberOfPages; }
            catch { return 1; }
        }

        // ── Place Signature (pixel coordinates) ─────────────────
        public PlaceSignatureResult PlaceSignature(
            int documentId, string pdfName, int pageNumber,
            string vendorName, int xPx, int yPx,
            int canvasWidth, int canvasHeight, bool isCopy)
        {
            if (!IsValidVendor(vendorName))
                return FailSig("Invalid vendor name.");

            var ps = _db.GetPageStatus(documentId, pageNumber);
            if (ps.IsConfirmed)
                return FailSig("Page is confirmed and locked.");
            if (ps.IsDisabled)
                return FailSig(string.Format("Page {0} has max {1} signatures.", pageNumber, _maxSigs));

            var dbResult = _db.SaveSignature(
                documentId, pdfName, pageNumber, vendorName,
                xPx, yPx, canvasWidth, canvasHeight, isCopy);

            var r = new PlaceSignatureResult();
            r.Success = true;
            r.SignatureID = dbResult.SignatureID;
            r.SignatureCount = dbResult.SignatureCount;
            r.IsDisabled = dbResult.IsDisabled;
            r.Message = string.Format("Signed. Count: {0}/{1}", dbResult.SignatureCount, _maxSigs);
            return r;
        }

        public List<SignatureRecord> GetSignatures(int documentId)
        {
            return _db.GetSignatures(documentId);
        }

        public void ConfirmSignatures(int documentId)
        {
            _db.ConfirmSignatures(documentId);
        }

        public void DeleteSignature(int sigId, int documentId, int pageNumber)
        {
            _db.DeleteSignature(sigId, documentId, pageNumber);
        }

        public PageStatusRecord GetPageStatus(int documentId, int pageNumber)
        {
            return _db.GetPageStatus(documentId, pageNumber);
        }

        private bool IsValidVendor(string name)
        {
            foreach (var v in Vendors)
                if (v.Equals(name, StringComparison.OrdinalIgnoreCase)) return true;
            return false;
        }

        private UploadResult FailUpload(string msg)
        {
            var r = new UploadResult(); r.Success = false; r.Message = msg; return r;
        }
        private PlaceSignatureResult FailSig(string msg)
        {
            var r = new PlaceSignatureResult(); r.Success = false; r.Message = msg; return r;
        }
    }

    public class UploadResult
    {
        public bool Success { get; set; }
        public int DocumentID { get; set; }
        public string PDFName { get; set; }
        public string SavedFileName { get; set; }
        public int TotalPages { get; set; }
        public string Message { get; set; }
    }

    public class PlaceSignatureResult
    {
        public bool Success { get; set; }
        public int SignatureID { get; set; }
        public int SignatureCount { get; set; }
        public bool IsDisabled { get; set; }
        public string Message { get; set; }
    }
}
