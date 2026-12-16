import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/revision_service.dart';

class GestionRevisionsScreen extends StatefulWidget {
  final String role;

  const GestionRevisionsScreen({super.key, required this.role});

  @override
  State<GestionRevisionsScreen> createState() => _GestionRevisionsScreenState();
}

class _GestionRevisionsScreenState extends State<GestionRevisionsScreen> {
  List<RevisionDocStaff> _documents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDocs();
  }

  Future<void> _loadDocs() async {
    setState(() => _isLoading = true);
    final list = await RevisionServiceStaff.fetchDocuments();
    if (!mounted) return;
    setState(() {
      _documents = list;
      _isLoading = false;
    });
  }

  void _ouvrirUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible d\'ouvrir le lien : $e')),
        );
      }
    }
  }

  void _supprimerDoc(RevisionDocStaff doc) async {
    final conf = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer ce support ?'),
        content: Text('Voulez-vous retirer "${doc.titre}" de l\'espace des candidats ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (conf == true) {
      final ok = await RevisionServiceStaff.deleteDocument(doc.id, urlPdf: doc.urlPdf);
      if (ok) {
        _loadDocs();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Support de révision retiré avec succès.')),
          );
        }
      }
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes o';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} Ko';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }

  InputDecoration _modernInputDecoration({
    required String hint,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 19, color: const Color(0xFF64748B))
          : null,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
      ),
    );
  }

  void _dialogAjouterDoc() {
    final titreCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String categorie = 'CODE';
    bool useManualUrl = false;
    bool isSaving = false;
    String? error;

    Uint8List? selectedFileBytes;
    String? selectedFileName;
    String? selectedFileSize;

    const categories = [
      {'id': 'CODE', 'label': 'Code', 'icon': Icons.menu_book_rounded},
      {'id': 'CONDUITE', 'label': 'Conduite', 'icon': Icons.directions_car_rounded},
      {'id': 'PANNEAUX', 'label': 'Panneaux', 'icon': Icons.traffic_rounded},
      {'id': 'MECANIQUE', 'label': 'Mécanique', 'icon': Icons.build_rounded},
      {'id': 'GENERAL', 'label': 'Général', 'icon': Icons.folder_rounded},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Poignée de glissement
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // En-tête moderne
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: Color(0xFF2563EB),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Partager un Cours PDF',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Importez un PDF depuis votre téléphone',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                      onPressed: isSaving ? null : () => Navigator.pop(ctx),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFF1F5F9),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            error!,
                            style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // ── ZONE IMPORT PDF OU LIEN URL ──
                if (!useManualUrl) ...[
                  const Text(
                    'Fichier PDF *',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 8),
                  if (selectedFileBytes == null)
                    InkWell(
                      onTap: isSaving
                          ? null
                          : () async {
                              try {
                                final result = await FilePicker.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: ['pdf'],
                                  withData: true,
                                );
                                if (result != null && result.files.isNotEmpty) {
                                  final file = result.files.first;
                                  final bytes = file.bytes;
                                  if (bytes == null) {
                                    setModalState(() => error = 'Impossible de lire le fichier sélectionné.');
                                    return;
                                  }
                                  setModalState(() {
                                    selectedFileBytes = bytes;
                                    selectedFileName = file.name;
                                    selectedFileSize = _formatFileSize(bytes.length);
                                    error = null;
                                    if (titreCtrl.text.trim().isEmpty) {
                                      titreCtrl.text = file.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
                                    }
                                  });
                                }
                              } catch (e) {
                                setModalState(() => error = 'Erreur lors de la sélection du fichier.');
                              }
                            },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F7FF),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF93C5FD), width: 1.5),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF2563EB).withValues(alpha: 0.10),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.upload_file_rounded, color: Color(0xFF2563EB), size: 28),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Choisir un fichier PDF sur le téléphone',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E40AF),
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Touchez ici pour parcourir vos documents',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFDC2626), size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedFileName ?? 'Document.pdf',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Prêt • ${selectedFileSize ?? "PDF"}',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF166534),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Retirer ce fichier',
                            icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B), size: 20),
                            onPressed: isSaving
                                ? null
                                : () => setModalState(() {
                                      selectedFileBytes = null;
                                      selectedFileName = null;
                                      selectedFileSize = null;
                                    }),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: isSaving
                          ? null
                          : () => setModalState(() {
                                useManualUrl = true;
                                error = null;
                              }),
                      icon: const Icon(Icons.link_rounded, size: 15),
                      label: const Text('Ou utiliser un lien URL', style: TextStyle(fontSize: 11.5)),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF64748B),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Lien direct vers le PDF (URL) *',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                      ),
                      TextButton.icon(
                        onPressed: isSaving
                            ? null
                            : () => setModalState(() {
                                  useManualUrl = false;
                                  error = null;
                                }),
                        icon: const Icon(Icons.upload_file_rounded, size: 15),
                        label: const Text('Importer un fichier', style: TextStyle(fontSize: 11.5)),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF2563EB),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: urlCtrl,
                    keyboardType: TextInputType.url,
                    style: const TextStyle(fontSize: 13.5),
                    decoration: _modernInputDecoration(
                      hint: 'https://...',
                      prefixIcon: Icons.link_rounded,
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // ── TITRE ──
                const Text(
                  'Titre du document *',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: titreCtrl,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: _modernInputDecoration(
                    hint: 'Ex: Code de la route - Priorités',
                    prefixIcon: Icons.title_rounded,
                  ),
                ),
                const SizedBox(height: 14),

                // ── CATÉGORIE EN PILULES ──
                const Text(
                  'Catégorie *',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    final id = cat['id'] as String;
                    final label = cat['label'] as String;
                    final icon = cat['icon'] as IconData;
                    final active = categorie == id;
                    return GestureDetector(
                      onTap: isSaving ? null : () => setModalState(() => categorie = id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: active ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              icon,
                              size: 15,
                              color: active ? Colors.white : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : const Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // ── DESCRIPTION ──
                const Text(
                  'Description ou Consignes (optionnel)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: _modernInputDecoration(
                    hint: 'Instructions pour les candidats...',
                  ),
                ),
                const SizedBox(height: 20),

                // ── BOUTON PUBLIER ──
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final titre = titreCtrl.text.trim();
                            if (titre.isEmpty) {
                              setModalState(() => error = 'Veuillez renseigner le titre du document.');
                              return;
                            }

                            if (useManualUrl) {
                              final url = urlCtrl.text.trim();
                              if (url.isEmpty || (!url.startsWith('http://') && !url.startsWith('https://'))) {
                                setModalState(() => error = 'Veuillez saisir un lien valide débutant par https:// ou http://');
                                return;
                              }
                            } else if (selectedFileBytes == null) {
                              setModalState(() => error = 'Veuillez choisir un fichier PDF sur votre téléphone.');
                              return;
                            }

                            setModalState(() {
                              isSaving = true;
                              error = null;
                            });

                            final messenger = ScaffoldMessenger.of(context);
                            String? uploadError;

                            if (useManualUrl) {
                              final ok = await RevisionServiceStaff.addDocument(
                                titre: titre,
                                description: descCtrl.text.trim(),
                                categorie: categorie,
                                urlPdf: urlCtrl.text.trim(),
                                taille: 'PDF',
                              );
                              if (!ok) uploadError = 'Erreur lors de la publication sur le cloud.';
                            } else {
                              uploadError = await RevisionServiceStaff.uploadPdfAndAddDocument(
                                fileBytes: selectedFileBytes!,
                                fileName: selectedFileName ?? 'cours.pdf',
                                titre: titre,
                                description: descCtrl.text.trim(),
                                categorie: categorie,
                                taille: selectedFileSize ?? 'PDF',
                              );
                            }

                            if (!ctx.mounted) return;

                            if (uploadError == null) {
                              Navigator.pop(ctx);
                              _loadDocs();
                              messenger.showSnackBar(
                                const SnackBar(
                                  backgroundColor: Color(0xFF10B981),
                                  content: Text('Le cours PDF a été partagé aux élèves avec succès !'),
                                ),
                              );
                            } else {
                              setModalState(() {
                                isSaving = false;
                                error = uploadError;
                              });
                            }
                          },
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_upload_rounded, color: Colors.white, size: 20),
                    label: Text(
                      isSaving ? 'Envoi du PDF en cours...' : 'Publier pour les élèves',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.5),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Supports de Révision PDF', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Gestion des cours partagés aux candidats', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: _loadDocs,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _dialogAjouterDoc,
        backgroundColor: const Color(0xFF2563EB),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nouveau Cours PDF', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _documents.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(Icons.menu_book_rounded, size: 48, color: Color(0xFF2563EB)),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Aucun support de révision publié',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Cliquez sur "Nouveau Cours PDF" ci-dessous pour partager un document que tous vos élèves pourront ouvrir depuis leur application.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 12, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _documents.length,
                  itemBuilder: (ctx, i) {
                    final d = _documents[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      elevation: 0,
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.picture_as_pdf, color: Color(0xFFDC2626), size: 24),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.titre,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                      Text(
                                        'Catégorie : ${d.categorie} • Ajouté le ${d.dateAjout}',
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
                                  tooltip: 'Supprimer',
                                  onPressed: () => _supprimerDoc(d),
                                ),
                              ],
                            ),
                            if (d.description.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                d.description,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                              ),
                            ],
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () => _ouvrirUrl(d.urlPdf),
                              child: Row(
                                children: [
                                  const Icon(Icons.link, size: 14, color: Color(0xFF2563EB)),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      d.urlPdf,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF2563EB), decoration: TextDecoration.underline),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text('Tester l\'ouverture', style: TextStyle(fontSize: 11, color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
