import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Business Card OCR',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      debugShowCheckedModeBanner: false,
      home: const MainScreen(),
    );
  }
}

// Contact model
class Contact {
  final String name;
  final String designation;
  final String company;
  final String email;
  final String phone;
  final String address;
  final File? frontImage;
  final File? backImage;

  Contact({
    required this.name,
    required this.designation,
    required this.company,
    required this.email,
    required this.phone,
    required this.address,
    this.frontImage,
    this.backImage,
  });
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final List<Contact> savedContacts = [];
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          BusinessCardOCRScreen(
            onContactSaved: (contact) {
              setState(() {
                savedContacts.add(contact);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${contact.name} saved successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
            },
          ),
          SavedContactsScreen(contacts: savedContacts),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.camera_alt), label: 'Scan'),
          BottomNavigationBarItem(icon: Icon(Icons.contacts), label: 'Saved'),
        ],
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}

class BusinessCardOCRScreen extends StatefulWidget {
  final Function(Contact) onContactSaved;

  const BusinessCardOCRScreen({super.key, required this.onContactSaved});

  @override
  State<BusinessCardOCRScreen> createState() => _BusinessCardOCRScreenState();
}

class _BusinessCardOCRScreenState extends State<BusinessCardOCRScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  File? _frontImage;
  File? _backImage;
  bool _isProcessing = false;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController companyController = TextEditingController();
  final TextEditingController designationController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    companyController.dispose();
    designationController.dispose();
    textRecognizer.close();
    super.dispose();
  }

  Future<void> _captureImage(bool isFront) async {
    try {
      final source = await _showImageSourceDialog();
      if (source == null) return;

      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (pickedFile != null) {
        setState(() {
          if (isFront) {
            _frontImage = File(pickedFile.path);
          } else {
            _backImage = File(pickedFile.path);
          }
        });
        await _recognizeText();
      }
    } catch (e) {
      _showErrorDialog('Error: ${e.toString()}');
    }
  }

  Future<ImageSource?> _showImageSourceDialog() async {
    return showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Image Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.blue),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.purple),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _recognizeText() async {
    if (_frontImage == null && _backImage == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      String combinedText = '';

      // Process front image
      if (_frontImage != null) {
        final frontInputImage = InputImage.fromFile(_frontImage!);
        final frontRecognizedText = await textRecognizer.processImage(
          frontInputImage,
        );
        combinedText += frontRecognizedText.text + '\n';
      }

      // Process back image
      if (_backImage != null) {
        final backInputImage = InputImage.fromFile(_backImage!);
        final backRecognizedText = await textRecognizer.processImage(
          backInputImage,
        );
        combinedText += backRecognizedText.text;
      }

      _extractAndFillData(combinedText);
    } catch (e) {
      _showErrorDialog('Error recognizing text: ${e.toString()}');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _extractAndFillData(String recognizedText) {
    nameController.clear();
    emailController.clear();
    phoneController.clear();
    addressController.clear();
    companyController.clear();
    designationController.clear();

    final emailRegex = RegExp(
      r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
    );
    final emailMatch = emailRegex.firstMatch(recognizedText);
    if (emailMatch != null) {
      emailController.text = emailMatch.group(0) ?? '';
    }

    final phoneRegex = RegExp(
      r'(?:\+\d{1,3}[-.\s]?)?\(?[0-9]{1,4}\)?[-.\s]?[0-9]{1,4}[-.\s]?[0-9]{1,9}',
    );
    final phoneMatch = phoneRegex.firstMatch(recognizedText);
    if (phoneMatch != null) {
      phoneController.text = phoneMatch.group(0)?.trim() ?? '';
    }

    final lines = recognizedText.split('\n');
    List<String> addressLines = [];

    bool nameSet = false;
    for (int i = 0; i < lines.length && !nameSet; i++) {
      final line = lines[i].trim();
      if (line.length > 2 &&
          !line.contains('@') &&
          !phoneRegex.hasMatch(line) &&
          !line.contains('http') &&
          line.split(' ').length <= 4 &&
          line.split(' ').length >= 1) {
        nameController.text = line;
        nameSet = true;
      }
    }

    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if ((lowerLine.contains('company') ||
              lowerLine.contains('ltd') ||
              lowerLine.contains('inc') ||
              lowerLine.contains('corp') ||
              lowerLine.contains('pvt') ||
              lowerLine.contains('solutions')) &&
          companyController.text.isEmpty &&
          line.trim().length > 2) {
        companyController.text = line.trim();
      }
    }

    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if ((lowerLine.contains('director') ||
              lowerLine.contains('manager') ||
              lowerLine.contains('ceo') ||
              lowerLine.contains('founder') ||
              lowerLine.contains('engineer') ||
              lowerLine.contains('developer') ||
              lowerLine.contains('consultant') ||
              lowerLine.contains('executive')) &&
          designationController.text.isEmpty &&
          line.trim().length > 2) {
        designationController.text = line.trim();
      }
    }

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.length > 5 &&
          !line.contains('@') &&
          !phoneRegex.hasMatch(line) &&
          !line.contains('http') &&
          !line.toLowerCase().contains('director') &&
          !line.toLowerCase().contains('manager') &&
          !line.toLowerCase().contains('engineer') &&
          !line.toLowerCase().contains('developer') &&
          line != nameController.text &&
          line != companyController.text &&
          line != designationController.text) {
        addressLines.add(line);
      }
    }

    if (addressLines.isNotEmpty) {
      addressController.text = addressLines.take(2).join(', ');
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _clearForm() {
    nameController.clear();
    emailController.clear();
    phoneController.clear();
    addressController.clear();
    companyController.clear();
    designationController.clear();
    setState(() {
      _frontImage = null;
      _backImage = null;
    });
  }

  void _saveContact() {
    if (nameController.text.isEmpty) {
      _showErrorDialog('Please enter at least a name');
      return;
    }

    final contact = Contact(
      name: nameController.text,
      designation: designationController.text,
      company: companyController.text,
      email: emailController.text,
      phone: phoneController.text,
      address: addressController.text,
      frontImage: _frontImage,
      backImage: _backImage,
    );

    widget.onContactSaved(contact);
    _clearForm();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Business Card OCR'), elevation: 0),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Front and Back Image Cards
              Row(
                children: [
                  Expanded(
                    child: _buildImageCard(
                      'Front Side',
                      _frontImage,
                      () => _captureImage(true),
                      Icons.credit_card,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildImageCard(
                      'Back Side',
                      _backImage,
                      () => _captureImage(false),
                      Icons.flip_to_back,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (_isProcessing)
                const Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Processing text...'),
                    ],
                  ),
                ),

              if (!_isProcessing &&
                  (_frontImage != null || _backImage != null)) ...[
                const Text(
                  'Contact Information',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 18),

                _buildTextField('Full Name', nameController),
                _buildTextField('Designation', designationController),
                _buildTextField('Company', companyController),
                _buildTextField('Email', emailController),
                _buildTextField('Phone Number', phoneController),
                _buildTextField('Address', addressController, maxLines: 3),

                const SizedBox(height: 28),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _clearForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[400],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Clear',
                          style: TextStyle(fontSize: 16, color: Colors.black),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saveContact,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Save Contact',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageCard(
    String label,
    File? image,
    VoidCallback onTap,
    IconData icon,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          border: Border.all(
            color: image != null ? Colors.blue : Colors.grey,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[100],
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: image != null ? Colors.blue : Colors.grey[300],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(10),
                  topRight: Radius.circular(10),
                ),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: image != null ? Colors.white : Colors.black87,
                ),
              ),
            ),
            Expanded(
              child: image != null
                  ? Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(10),
                            bottomRight: Radius.circular(10),
                          ),
                          child: Image.file(
                            image,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.white,
                                size: 20,
                              ),
                              onPressed: onTap,
                              padding: const EdgeInsets.all(4),
                              constraints: const BoxConstraints(),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, size: 50, color: Colors.grey[400]),
                          const SizedBox(height: 8),
                          const Text(
                            'Tap to add',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.grey),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.blue, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}

class SavedContactsScreen extends StatelessWidget {
  final List<Contact> contacts;

  const SavedContactsScreen({Key? key, required this.contacts})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Contacts'), elevation: 0),
      body: contacts.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.contacts, size: 100, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No saved contacts yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: contacts.length,
              itemBuilder: (context, index) {
                final contact = contacts[index];
                return _buildContactCard(context, contact, index);
              },
            ),
    );
  }

  Widget _buildContactCard(BuildContext context, Contact contact, int index) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.blue,
                  child: Text(
                    contact.name.isNotEmpty
                        ? contact.name[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contact.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (contact.designation.isNotEmpty)
                        Text(
                          contact.designation,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Show card images if available
            if (contact.frontImage != null || contact.backImage != null) ...[
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (contact.frontImage != null)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _showImageDialog(
                          context,
                          contact.frontImage!,
                          'Front Side',
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                contact.frontImage!,
                                height: 100,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Front',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (contact.frontImage != null && contact.backImage != null)
                    const SizedBox(width: 12),
                  if (contact.backImage != null)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _showImageDialog(
                          context,
                          contact.backImage!,
                          'Back Side',
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                contact.backImage!,
                                height: 100,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Back',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],

            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            if (contact.company.isNotEmpty)
              _buildInfoRow(Icons.business, 'Company', contact.company),
            if (contact.email.isNotEmpty)
              _buildInfoRow(Icons.email, 'Email', contact.email),
            if (contact.phone.isNotEmpty)
              _buildInfoRow(Icons.phone, 'Phone', contact.phone),
            if (contact.address.isNotEmpty)
              _buildInfoRow(Icons.location_on, 'Address', contact.address),
          ],
        ),
      ),
    );
  }

  void _showImageDialog(BuildContext context, File image, String title) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(title),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            InteractiveViewer(child: Image.file(image)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
