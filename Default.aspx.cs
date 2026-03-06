// File: Default.aspx.cs
// Code-behind for main page
// FIX CS0103: Removed hfCurrentPage (field doesn't exist in .aspx)
// FIX: Replaced $ string interpolation with string.Format() for C# 5

using System;
using System.Web.UI;
using DigitalSignatureSystem.BLL;

namespace DigitalSignatureSystem
{
    public partial class Default : Page
    {
        private SignatureManager _mgr = new SignatureManager();

        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
            {
                // Fresh load — nothing to initialize
            }
        }

        // =============================================
        //  UPLOAD BUTTON CLICK
        // =============================================
        protected void btnUpload_Click(object sender, EventArgs e)
        {
            var file = Request.Files["fileUpload"];

            if (file == null || file.ContentLength == 0)
            {
                ShowAlert("Please select a PDF file first.", "error");
                return;
            }

            try
            {
                var result = _mgr.UploadPDF(file);

                if (!result.Success)
                {
                    ShowAlert(result.Message, "error");
                    return;
                }

                // Store in hidden fields (hfCurrentPage removed — not in .aspx)
                hfDocumentID.Value = result.DocumentID.ToString();
                hfPDFName.Value = result.PDFName;
                hfSavedFile.Value = result.SavedFileName;
                hfTotalPages.Value = result.TotalPages.ToString();

                // Show signature panel
                pnlSignature.Visible = true;

                // FIX: Use string.Format instead of $ interpolation (C# 5 compatible)
                ShowAlert(string.Format("PDF uploaded! Total pages: {0}", result.TotalPages), "success");
            }
            catch (Exception ex)
            {
                ShowAlert("Upload failed: " + ex.Message, "error");
            }
        }

        // =============================================
        //  CONFIRM BUTTON CLICK
        // =============================================
        protected void btnConfirm_Click(object sender, EventArgs e)
        {
            int docId;
            if (!int.TryParse(hfDocumentID.Value, out docId) || docId <= 0)
            {
                ShowAlert("No document loaded.", "error");
                return;
            }

            try
            {
                _mgr.ConfirmSignatures(docId);

                pnlSignature.Visible = false;
                pnlConfirmed.Visible = true;

                ShowAlert("All signatures confirmed and locked successfully!", "success");
            }
            catch (Exception ex)
            {
                ShowAlert("Confirmation failed: " + ex.Message, "error");
            }
        }

        // =============================================
        //  HELPER: Show Alert Panel
        // =============================================
        private void ShowAlert(string message, string type)
        {
            pnlAlert.Visible = true;
            alertBox.InnerHtml = message;

            switch (type)
            {
                case "success":
                    alertBox.Attributes["class"] = "alert alert-success";
                    break;
                case "error":
                    alertBox.Attributes["class"] = "alert alert-error";
                    break;
                case "warning":
                    alertBox.Attributes["class"] = "alert alert-warning";
                    break;
                default:
                    alertBox.Attributes["class"] = "alert alert-info";
                    break;
            }
        }
    }
}
