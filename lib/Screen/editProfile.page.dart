import 'dart:developer';
import 'dart:io';
import 'package:another_flushbar/flushbar.dart';
import 'package:dio/dio.dart';
import 'package:eduma_app/config/network/api.state.dart';
import 'package:eduma_app/config/utils/navigatorKey.dart';
import 'package:eduma_app/config/utils/pretty.dio.dart';
import 'package:eduma_app/data/Controller/updateProfileController.dart';
import 'package:eduma_app/data/Model/profileModel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

// Custom showSuccessMessage implementation
Future<void> showSuccessMessage(BuildContext context, String message) async {
  if (!context.mounted) return;

  await Flushbar(
    message: message,
    duration: const Duration(seconds: 3),
    backgroundColor: Color(0xFF001E6C),
    flushbarPosition: FlushbarPosition.TOP,
    margin: EdgeInsets.all(8.w),
    borderRadius: BorderRadius.circular(8.r),
  ).show(context);
}

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage>
    with UpdateProfile<EditProfilePage> {
  File? pickedFile;
  bool isLoading = false;

  /// Backend se aayi hui profile. Isi se saare textfield fill hote hain.
  ProfileModel? profile;
  bool isProfileError = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    bioController.dispose();
    cityController.dispose();
    stateController.dispose();
    countryController.dispose();
    addressController.dispose();
    super.dispose();
  }

  /// Screen khulte hi har baar backend se latest profile lata hai.
  Future<void> loadProfile() async {
    try {
      final data = await APIStateNetwork(createDio()).profile();
      if (!mounted) return;
      nameController.text = data.displayName;
      emailController.text = data.email;
      phoneController.text = data.phone;
      bioController.text = data.bio;
      cityController.text = data.city;
      stateController.text = data.state;
      countryController.text = data.country;
      addressController.text = data.address;
      setState(() => profile = data);
    } catch (e) {
      log("Load Profile Error: $e");
      if (mounted) setState(() => isProfileError = true);
    }
  }

  void retryLoadProfile() {
    setState(() => isProfileError = false);
    loadProfile();
  }

  Future<void> pickAnyFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );

    if (result != null) {
      setState(() {
        pickedFile = File(result.files.single.path!);
      });
    } else {
      debugPrint("File picking cancelled");
    }
  }

  Future<void> saveProfileAndAvatar() async {
    if (!formKey.currentState!.validate() || isLoading) return;

    setState(() => isLoading = true);

    try {
      final service = APIStateNetwork(createDio());

      // 1. Avatar upload if an image is selected
      bool avatarSuccess = true;
      if (pickedFile != null) {
        final avatarFile = File(pickedFile!.path);
        final avatarResponse = await service.updateAvater(avatarFile);

        avatarSuccess = avatarResponse.success == true;
        if (!avatarSuccess && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: Colors.red,
              content: Text("Avatar Update Failed"),
            ),
          );
        }
      }

      // 2. Profile save API
      FormData formData = FormData.fromMap({
        // Naam badla nahi to backend wala first name hi rahega.
        "first_name": nameController.text == profile!.displayName
            ? profile!.firstName
            : nameController.text,
        "last_name": profile!.lastName,
        "display_name": nameController.text,
        // Email app se badalna band hai, backend wala hi wapas jata hai.
        "email": profile!.email,
        "phone": phoneController.text,
        "bio": bioController.text,
        "address": addressController.text,
        "city": cityController.text,
        "state": stateController.text,
        "country": countryController.text,
        "postal_code": profile!.postalCode,
        if (pickedFile != null)
          "image": await MultipartFile.fromFile(
            pickedFile!.path,
            filename: pickedFile!.path.split('/').last,
          ),
      });

      final profileResponse = await service.updateProfileFormData(formData);
      bool profileSuccess = profileResponse.success == true;

      if (mounted && avatarSuccess && profileSuccess) {
        // Show success message and wait for it to dismiss
        await showSuccessMessage(context, "Profile updated successfully ✅");

        // Check if the route can be popped after Flushbar dismisses
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        } else if (mounted) {
          log("Cannot pop: No route available to pop");
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: Colors.yellow,
              content: Text("Navigation not possible, route already dismissed"),
            ),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.red,
            content: Text("Something went wrong"),
          ),
        );
      }
    } catch (e) {
      log("Save Profile Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: Colors.red, content: Text("Error: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  /// Nayi chuni hui photo, nahi to backend wali photo.
  Widget _buildAvatar() {
    final size = 100.w;
    final placeholder = ColoredBox(
      color: Colors.grey.shade300,
      child: Icon(Icons.person, size: 50.w, color: Colors.white),
    );
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: pickedFile != null
            ? Image.file(pickedFile!, fit: BoxFit.cover)
            : profile!.avatarUrl.isEmpty
            ? placeholder
            : Image.network(
                profile!.avatarUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : placeholder,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }

  /// Profile aane tak loading, aur na aaye to Retry.
  Widget _buildLoadingOrRetry() {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF001E6C),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: isProfileError
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Profile could not be loaded",
                    style: GoogleFonts.roboto(
                      fontSize: 16.sp,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001E6C),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: retryLoadProfile,
                    child: const Text("Retry"),
                  ),
                ],
              )
            : const CircularProgressIndicator(color: Color(0xFF001E6C)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (profile == null) return _buildLoadingOrRetry();
    return Scaffold(
      backgroundColor: const Color(0xFF001E6C),
      body: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: 31.h),
              Row(
                children: [
                  SizedBox(width: 20.w),
                  InkWell(
                    onTap: isLoading
                        ? null
                        : () {
                            if (mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                    child: Container(
                      width: 37.w,
                      height: 37.h,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.fromARGB(255, 23, 47, 111),
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 20.sp,
                      ),
                    ),
                  ),
                  SizedBox(width: 50.w),
                  Text(
                    "Complete your Profile",
                    style: GoogleFonts.roboto(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: -1,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 30.h),
              Container(
                // height: MediaQuery.of(context).size.height * 2 / 1.2,
                width: MediaQuery.of(context).size.width,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(40.r),
                    topRight: Radius.circular(40.r),
                  ),
                  color: Colors.white,
                ),
                child: Padding(
                  padding: EdgeInsets.only(left: 20.w, right: 20.w, top: 30.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: _buildAvatar()),
                      SizedBox(height: 20.h),
                      ProfileBody(
                        name: "You are a",
                        controller: nameController,
                        type: TextInputType.name,
                      ),
                      SizedBox(height: 20.h),
                      ProfileBody(
                        name: "Email",
                        controller: emailController,
                        type: TextInputType.emailAddress,
                        readOnly: true,
                      ),
                      SizedBox(height: 20.h),
                      ProfileBody(
                        name: "Phone",
                        controller: phoneController,
                        type: TextInputType.phone,
                        maxLength: 10,
                      ),
                      SizedBox(height: 20.h),
                      ProfileBody(
                        name: "City",
                        controller: cityController,
                        type: TextInputType.text,
                      ),
                      SizedBox(height: 20.h),
                      ProfileBody(
                        name: "State",
                        controller: stateController,
                        type: TextInputType.text,
                      ),
                      SizedBox(height: 20.h),
                      ProfileBody(
                        name: "Country",
                        controller: countryController,
                        type: TextInputType.text,
                      ),
                      SizedBox(height: 20.h),
                      ProfileBody(
                        name: "Address",
                        controller: addressController,
                        type: TextInputType.streetAddress,
                      ),
                      SizedBox(height: 20.h),
                      Text(
                        "Upload Profile",
                        style: GoogleFonts.roboto(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF4D4D4D),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      InkWell(
                        onTap: pickAnyFile,
                        child: Container(
                          width: MediaQuery.of(context).size.width,
                          height: 60.h,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(40.r),
                            border: Border.all(
                              color: const Color.fromARGB(25, 0, 0, 0),
                            ),
                          ),
                          child: Row(
                            children: [
                              pickedFile == null
                                  ? Container(
                                      margin: EdgeInsets.only(left: 16.w),
                                      width: 91.w,
                                      height: 35.h,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          30.r,
                                        ),
                                        color: const Color(0xFF001E6C),
                                      ),
                                      child: Center(
                                        child: Text(
                                          "Choose File",
                                          style: GoogleFonts.roboto(
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w400,
                                            color: const Color(0xFFFFFFFF),
                                          ),
                                        ),
                                      ),
                                    )
                                  : Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          left: 10.w,
                                          right: 10.w,
                                        ),
                                        child: Text(
                                          "Picked File: ${pickedFile!.path.split('/').last}",
                                          style: GoogleFonts.roboto(
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 20.h),
                      Text(
                        "About",
                        style: GoogleFonts.roboto(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF4D4D4D),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      TextFormField(
                        keyboardType: TextInputType.text,
                        controller: bioController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          contentPadding: EdgeInsets.only(
                            left: 20.w,
                            right: 10.w,
                            top: 15.h,
                            bottom: 15.h,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(40.r),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(25, 0, 0, 0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(40.r),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(25, 0, 0, 0),
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(40.r),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(25, 0, 0, 0),
                            ),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(40.r),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(25, 0, 0, 0),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 30.h),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(400.w, 52.h),
                          backgroundColor: const Color(0xFF001E6C),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(40.r),
                            side: BorderSide.none,
                          ),
                        ),
                        onPressed: isLoading ? null : saveProfileAndAvatar,
                        child: isLoading
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                "Save Profile",
                                style: GoogleFonts.roboto(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                      SizedBox(height: 10.h),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileBody extends StatelessWidget {
  final String name;
  final TextEditingController controller;
  final TextInputType type;
  final int? maxLength;

  /// true = sirf dikhega, badal nahi sakte.
  final bool readOnly;

  const ProfileBody({
    super.key,
    required this.name,
    required this.controller,
    required this.type,
    this.maxLength,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: GoogleFonts.roboto(
            fontSize: 13.sp,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF4D4D4D),
          ),
        ),
        SizedBox(height: 10.h),
        TextFormField(
          maxLength: maxLength,
          keyboardType: type,
          controller: controller,
          readOnly: readOnly,
          canRequestFocus: !readOnly,
          style: readOnly ? TextStyle(color: Colors.grey.shade600) : null,
          decoration: InputDecoration(
            filled: readOnly,
            fillColor: Colors.grey.shade200,
            suffixIcon: readOnly
                ? Icon(Icons.lock_outline, color: Colors.grey.shade600)
                : null,
            counterText: "",
            contentPadding: EdgeInsets.only(
              left: 20.w,
              right: 10.w,
              top: 15.h,
              bottom: 15.h,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(40.r),
              borderSide: const BorderSide(color: Color.fromARGB(25, 0, 0, 0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(40.r),
              borderSide: const BorderSide(color: Color(0xFF3e64de)),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(40.r),
              borderSide: const BorderSide(color: Color.fromARGB(25, 0, 0, 0)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(40.r),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
          validator: (value) {
            if (readOnly) return null;
            if (value == null || value.isEmpty) {
              return "$name is required";
            }
            return null;
          },
        ),
      ],
    );
  }
}
