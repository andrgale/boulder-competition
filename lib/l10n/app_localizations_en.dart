// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get competitionDescription => 'Description';

  @override
  String get competitionDate => 'Date';

  @override
  String get boulderLabelNumber => 'Nr Boulder';

  @override
  String get competitionMessageCustom1 => 'Race Modification';

  @override
  String get competitionMessageCustom2 => 'New Race';

  @override
  String get competitionMessageCustom3 => 'Competition Management';

  @override
  String get competitionMessageCustom4 => 'Rescue...';

  @override
  String get competitionMessageCustom5 => 'Print QR code card';

  @override
  String get competitionMessageCustom6 => 'Required field';

  @override
  String get competitionMessageCustom7 => 'Nr Finalists';

  @override
  String get competitionMessageCustom8 => 'Nr Max Registrations';

  @override
  String get competitionMessageCustom9 => 'Slots Enabling';

  @override
  String get competitionMessageCustom10 => 'First Slot Registered';

  @override
  String get competitionMessageCustom11 => 'Second Slot Registered';

  @override
  String get competitionMessageCustom12 => 'Registration Fee';

  @override
  String get competitionMessageCustom13 => 'Notes';

  @override
  String get competitionMessageCustom14 => 'Registration closed';

  @override
  String get competitionMessageCustom15 => 'Competition closed';

  @override
  String get competitionMessageCustom16 => 'Attendance management';

  @override
  String get competitionMessageCustom17 => 'Payment management';

  @override
  String get competitionMessageCustom18 => 'Gift management';

  @override
  String get competitionMessageCustom19 => 'Error generating the QR badge:';

  @override
  String get competitionMessageCustom20 =>
      'You do not have permission to modify competitions';

  @override
  String get competitionMessageCustom21 => 'Please select the competition date';

  @override
  String get competitionMessageCustom22 =>
      'Enter a maximum number of registrations greater than 0';

  @override
  String get competitionMessageCustom23 =>
      'The total number of registrations for the first and second time slots cannot exceed the maximum number of registrations';

  @override
  String get competitionMessageCustom24 => 'Competition updated';

  @override
  String get competitionMessageCustom25 => 'Competition created';

  @override
  String get competitionMessageCustom26 => 'Delete Competition';

  @override
  String get competitionMessageCustom27 => 'Delete';

  @override
  String get competitionMessageCustom28 =>
      'An open competition already exists: close it before creating a new one.';

  @override
  String get competitionMessageCustom29 => 'Competitions';

  @override
  String get competitionMessageCustom30 =>
      'Close the open competition before creating a new one';

  @override
  String get competitionMessageCustom31 => 'Search Competition';

  @override
  String get competitionMessageCustom32 => 'Open Competitions Only';

  @override
  String get competitionMessageCustom33 => 'No Competitions';

  @override
  String get competitionMessageCustom34 => 'Closed';

  @override
  String get competitionMessageCustom35 => 'Open';

  @override
  String get competitionMessageCustom36 => 'Status';

  @override
  String get competitionMessageCustom37 => 'Actions';

  @override
  String get competitionMessageCustom38 => 'Competition not found';

  @override
  String get competitionMessageCustom39 =>
      'Scan the QR code with your camera for check-in';

  @override
  String get categoryMessageCustom1 => 'Category deleted';

  @override
  String categoryMessageCustom2(Object error) {
    return 'Error: $error';
  }

  @override
  String categoryMessageCustom3(Object competitionName) {
    return 'Categories - $competitionName';
  }

  @override
  String get categoryMessageCustom4 => 'No categories';

  @override
  String get categoryMessageCustom5 =>
      'You do not have permission to edit categories';

  @override
  String get categoryMessageCustom6 => 'Edit category';

  @override
  String get categoryMessageCustom7 => 'New category';

  @override
  String get categoryMessageCustom8 => 'Name';

  @override
  String get categoryMessageCustom9 => 'Required';

  @override
  String get categoryMessageCustom10 => 'M';

  @override
  String get categoryMessageCustom11 => 'F';

  @override
  String get categoryMessageCustom12 => 'Age min';

  @override
  String get categoryMessageCustom13 => 'Age max';

  @override
  String get categoryMessageCustom14 => 'Update';

  @override
  String get categoryMessageCustom15 => 'Create';

  @override
  String get boulderMessageCustom1 => 'Boulder deleted';

  @override
  String boulderMessageCustom2(Object error) {
    return 'Error: $error';
  }

  @override
  String boulderMessageCustom3(Object competitionName) {
    return 'Boulders - $competitionName';
  }

  @override
  String get boulderMessageCustom4 => 'Finals only';

  @override
  String get boulderMessageCustom5 => 'No boulders';

  @override
  String boulderMessageCustom6(Object number) {
    return 'Boulder $number';
  }

  @override
  String get boulderMessageCustom7 => 'FINAL';

  @override
  String boulderMessageCustom8(Object difficulty, Object color, Object value) {
    return 'Diff: $difficulty | Color: $color | Value: $value';
  }

  @override
  String get boulderMessageCustom9 => 'Edit Boulder';

  @override
  String get boulderMessageCustom10 => 'New Boulder';

  @override
  String get boulderMessageCustom11 => 'Boulder number';

  @override
  String get boulderMessageCustom12 => 'Required';

  @override
  String get boulderMessageCustom13 => 'Difficulty';

  @override
  String get boulderMessageCustom14 => 'Easy';

  @override
  String get boulderMessageCustom15 => 'Hard';

  @override
  String get boulderMessageCustom16 => 'Color';

  @override
  String get boulderMessageCustom17 => 'No color';

  @override
  String get boulderMessageCustom18 => '⚪ White';

  @override
  String get boulderMessageCustom19 => '🟡 Yellow';

  @override
  String get boulderMessageCustom20 => '🟢 Green';

  @override
  String get boulderMessageCustom21 => '🔵 Blue';

  @override
  String get boulderMessageCustom22 => '🔴 Red';

  @override
  String get boulderMessageCustom23 => '⚫ Black';

  @override
  String get boulderMessageCustom24 => 'Print QR card';

  @override
  String get boulderMessageCustom25 => 'Finals only';

  @override
  String get boulderMessageCustom26 =>
      'The boulder will be available only in the final phase';

  @override
  String get boulderMessageCustom27 => 'Theoretical value';

  @override
  String get boulderMessageCustom28 => 'Boulders to create';

  @override
  String get boulderMessageCustom29 => 'Allowed values: 1 to 20';

  @override
  String get boulderMessageCustom30 => 'Enter a number';

  @override
  String get boulderMessageCustom31 => 'Allowed value: 1-20';

  @override
  String get boulderMessageCustom32 => 'Update';

  @override
  String get boulderMessageCustom33 => 'Create';

  @override
  String get boulderMessageCustom34 => 'BOULDER';

  @override
  String boulderMessageCustom35(Object difficulty) {
    return 'Difficulty: $difficulty / 10';
  }

  @override
  String get boulderMessageCustom36 => 'Scan to register the top';

  @override
  String registrationMessageCustom1(Object inserted, Object discarded) {
    return 'Import completed - Inserted: $inserted Discarded: $discarded';
  }

  @override
  String get registrationMessageCustom2 => 'Registration deleted';

  @override
  String registrationMessageCustom3(Object action) {
    return 'Registrations closed: $action not available';
  }

  @override
  String registrationMessageCustom4(Object action) {
    return 'Maximum registrations reached: $action not available';
  }

  @override
  String get registrationMessageCustom5 => 'Import CSV';

  @override
  String get registrationMessageCustom6 => 'New registration';

  @override
  String registrationMessageCustom7(Object competitionName) {
    return 'Registrations - $competitionName';
  }

  @override
  String get registrationMessageCustom8 =>
      'Registrations for this competition are closed. It is not possible to add new athletes or import CSV.';

  @override
  String registrationMessageCustom9(Object current, Object max) {
    return 'Maximum number of registrations reached ($current/$max). It is not possible to add new athletes or import CSV.';
  }

  @override
  String get registrationMessageCustom10 =>
      'Search bib, lastname or given firstname or club or category...';

  @override
  String get registrationMessageCustom11 => 'No registrations';

  @override
  String get registrationMessageCustom12 => 'Boulder';

  @override
  String get registrationMessageCustom13 => 'Athlete not present';

  @override
  String get registrationMessageCustom14 => 'Invalid email';

  @override
  String get registrationMessageCustom15 =>
      'Email already present in this competition';

  @override
  String get registrationMessageCustom16 =>
      'First turn is full, please select another option';

  @override
  String get registrationMessageCustom17 =>
      'Second turn is full, please select another option';

  @override
  String get registrationMessageCustom18 => 'Edit registration';

  @override
  String get registrationMessageCustom19 => 'New registration';

  @override
  String get registrationMessageCustom20 => 'Lastname';

  @override
  String get registrationMessageCustom21 => 'Firstname';

  @override
  String get registrationMessageCustom22 => 'Required';

  @override
  String get registrationMessageCustom23 => 'Email';

  @override
  String get registrationMessageCustom24 => 'Email required';

  @override
  String get registrationMessageCustom25 => 'Invalid email format';

  @override
  String get registrationMessageCustom26 => 'Club';

  @override
  String get registrationMessageCustom27 => 'Bib';

  @override
  String get registrationMessageCustom28 => 'Sex';

  @override
  String get registrationMessageCustom29 => 'Male';

  @override
  String get registrationMessageCustom30 => 'Female';

  @override
  String get registrationMessageCustom31 => 'Birth date';

  @override
  String get registrationMessageCustom32 => 'Required field';

  @override
  String get registrationMessageCustom33 => 'First turn';

  @override
  String get registrationMessageCustom34 =>
      'Turn management not active for this competition';

  @override
  String get registrationMessageCustom35 => 'Turn is full';

  @override
  String get registrationMessageCustom36 => 'Second turn';

  @override
  String get registrationMessageCustom37 => 'Present';

  @override
  String get registrationMessageCustom38 => 'Paid';

  @override
  String get registrationMessageCustom39 => 'Gift';

  @override
  String get registrationMessageCustom40 => 'Update';

  @override
  String get registrationGymPick => 'Choose from gym members';

  @override
  String get registrationGymSearchHint =>
      'Search by surname, name or member no.';

  @override
  String get registrationGymMinChars => 'Type at least 2 characters';

  @override
  String get registrationGymNoResults => 'No active member found';

  @override
  String get registrationGymNotConfigured =>
      'Gym integration not configured: the GYM_SOCI_* secrets of the soci-palestra function are missing.';

  @override
  String get registrationGymForbidden =>
      'You are not allowed to search gym members (soci.palestra.read).';

  @override
  String get registrationGymError =>
      'The gym did not answer or refused the request: check the integration id and secret.';

  @override
  String get registrationGymNetwork =>
      'Search failed: check the connection and try again.';

  @override
  String get registrationGymNoEmail => 'no email';

  @override
  String registrationGymMemberNr(String nr) {
    return 'Member no. $nr';
  }

  @override
  String registrationGymLinked(String socio) {
    return 'Details copied from gym member $socio';
  }

  @override
  String get registrationGymMissingEmail =>
      'The member has no email at the gym: enter it before saving.';

  @override
  String get registrationGymUnlink => 'Unlink from gym member';

  @override
  String get registrationGymAlreadyRegistered =>
      'This gym member is already registered for the competition.';

  @override
  String get registrationGymPrivacyNote =>
      'Active members only. The gym logs every search with your user.';

  @override
  String get registrationMessageCustom41 => 'Create';

  @override
  String get checkinMessageCustom1 => 'Export PDF';

  @override
  String get checkinMessageCustom2 => 'Search bib, lastname, firstname...';

  @override
  String get checkinMessageCustom3 => 'No registrations found';

  @override
  String get checkinMessageCustom4 => 'Registered';

  @override
  String get checkinMessageCustom5 => 'Present';

  @override
  String get checkinMessageCustom6 => 'Paid';

  @override
  String get checkinMessageCustom7 => 'Gift';

  @override
  String get checkinMessageCustom8 => 'Tap the icons to update: ';

  @override
  String get checkinMessageCustom9 =>
      'Check-in management disabled for this competition';

  @override
  String get checkinMessageCustom10 => 'Remove presence';

  @override
  String get checkinMessageCustom11 => 'Mark present';

  @override
  String get checkinMessageCustom12 => 'Presence management not enabled';

  @override
  String get checkinMessageCustom13 => 'Cancel payment';

  @override
  String get checkinMessageCustom14 => 'Mark paid';

  @override
  String get checkinMessageCustom15 => 'Payment management not enabled';

  @override
  String get checkinMessageCustom16 => 'Cancel gift';

  @override
  String get checkinMessageCustom17 => 'Mark gift';

  @override
  String get checkinMessageCustom18 => 'Gifts not enabled';

  @override
  String get checkinMessageCustom19 => 'Check-in Race';

  @override
  String get checkinMessageCustom20 => 'Manage presence, payments and gifts';

  @override
  String get checkinMessageCustom21 => 'Search race';

  @override
  String get checkinMessageCustom22 => 'Open only';

  @override
  String get checkinMessageCustom23 => 'No races found';

  @override
  String get checkinMessageCustom24 => 'Registrations';

  @override
  String get checkinMessageCustom25 => 'Description';

  @override
  String get checkinMessageCustom26 => 'Race date';

  @override
  String get checkinMessageCustom27 => 'Status';

  @override
  String get checkinMessageCustom28 => 'Presence';

  @override
  String get checkinMessageCustom29 => 'Payments';

  @override
  String get checkinMessageCustom30 => 'Gifts';

  @override
  String get checkinMessageCustom31 => 'Actions';

  @override
  String get checkinMessageCustom32 => 'Disable presence management';

  @override
  String get checkinMessageCustom33 => 'Enable presence management';

  @override
  String get checkinMessageCustom34 => 'Disable payment management';

  @override
  String get checkinMessageCustom35 => 'Enable payment management';

  @override
  String get checkinMessageCustom36 => 'Disable gifts management';

  @override
  String get checkinMessageCustom37 => 'Enable gifts management';

  @override
  String get checkinMessageCustom38 => 'Open';

  @override
  String get checkinMessageCustom39 => 'Closed';

  @override
  String get checkinMessageCustom40 => 'Presence management';

  @override
  String get checkinMessageCustom41 => 'Payment management';

  @override
  String get checkinMessageCustom42 => 'Gifts management';

  @override
  String get checkinMessageCustom43 => 'Tap the icons to enable/disable';

  @override
  String get checkinMessageCustom44 => 'TOTALS';

  @override
  String checkinMessageCustom45(Object amount) {
    return 'Total amount collected: $amount';
  }

  @override
  String checkinMessageCustom46(Object date) {
    return 'Athletes check-in — $date';
  }

  @override
  String checkinMessageCustom47(Object datetime) {
    return 'Generated on $datetime';
  }

  @override
  String checkinMessageCustom48(Object page, Object total) {
    return 'Page $page of $total';
  }

  @override
  String get administrationMessaggeCustom1 => 'Roles';

  @override
  String get administrationMessaggeCustom2 =>
      'Define application roles and assign menus and permissions.';

  @override
  String get administrationMessaggeCustom3 => 'Permissions';

  @override
  String get administrationMessaggeCustom4 =>
      'Manage permission codes and associated activities.';

  @override
  String get administrationMessaggeCustom5 => 'Menu';

  @override
  String get administrationMessaggeCustom6 =>
      'Configure menu structure and platform visibility.';

  @override
  String get administrationMessaggeCustom7 => 'Users';

  @override
  String get administrationMessaggeCustom8 =>
      'Assign roles to registered users.';

  @override
  String get administrationMessaggeCustom9 => 'Email';

  @override
  String get administrationMessaggeCustom10 =>
      'Manage configurations, templates and email sending settings.';

  @override
  String get administrationMessaggeCustom11 => 'Security and Templates';

  @override
  String get administrationMessaggeCustom12 =>
      'Manage roles, permissions, menu and users';

  @override
  String get administrationMessaggeCustom13 => 'Development tools';

  @override
  String get administrationMessaggeCustom14 => 'Reset client configuration';

  @override
  String get administrationMessaggeCustom15 =>
      'The device will be disconnected from the current client. The application will close automatically: at restart you will need to enter the client code and password again.';

  @override
  String get administrationMessaggeCustom16 => 'Cancel';

  @override
  String get administrationMessaggeCustom17 => 'Confirm reset';

  @override
  String get administrationMessaggeCustom18 => 'Reset completed';

  @override
  String get administrationMessaggeCustom19 =>
      'The application will be closed. Reopen it to enter the new client code and password.';

  @override
  String get administrationMessaggeCustom20 => 'Close now';

  @override
  String get administrationMessaggeCustom21 => 'Force language (test only)';

  @override
  String get administrationMessaggeCustom22 =>
      'Current language: automatic (operating system)';

  @override
  String administrationMessaggeCustom23(Object code) {
    return 'Forced language: $code';
  }

  @override
  String get administrationMessaggeCustom24 => 'Automatic';

  @override
  String get administrationMessaggeCustom25 => 'Delete menu item';

  @override
  String administrationMessaggeCustom26(Object label) {
    return 'Do you want to delete \"$label\"?\nChild submenus will be deleted in cascade.';
  }

  @override
  String administrationMessaggeCustom27(Object error) {
    return 'Error: $error';
  }

  @override
  String get administrationMessaggeCustom28 => 'New Item';

  @override
  String get administrationMessaggeCustom29 => 'Translations';

  @override
  String get administrationMessaggeCustom30 => 'Add child';

  @override
  String get administrationMessaggeCustom31 => 'Edit';

  @override
  String get administrationMessaggeCustom32 => 'Delete';

  @override
  String get administrationMessaggeCustom33 => 'No menu items configured';

  @override
  String get administrationMessaggeCustom34 => 'Item deleted';

  @override
  String get administrationMessaggeCustom36 => 'Navigation structure';

  @override
  String get administrationMessaggeCustom37 => 'Edit Menu Item';

  @override
  String get administrationMessaggeCustom38 => 'New Menu Item';

  @override
  String get administrationMessaggeCustom39 => 'Navigation item configuration';

  @override
  String get administrationMessaggeCustom40 => 'Saving...';

  @override
  String get administrationMessaggeCustom41 => 'Save';

  @override
  String get administrationMessaggeCustom42 => 'Label';

  @override
  String get administrationMessaggeCustom43 => 'Required field';

  @override
  String get administrationMessaggeCustom44 => 'Route';

  @override
  String get administrationMessaggeCustom45 => '/dashboard';

  @override
  String get administrationMessaggeCustom46 => 'Must start with /';

  @override
  String get administrationMessaggeCustom47 => 'Icon';

  @override
  String get administrationMessaggeCustom48 => '— none —';

  @override
  String administrationMessaggeCustom49(Object icon) {
    return '$icon (non standard)';
  }

  @override
  String get administrationMessaggeCustom50 => 'Order';

  @override
  String get administrationMessaggeCustom51 => 'Parent item';

  @override
  String get administrationMessaggeCustom52 =>
      'Leave empty to create a top-level item';

  @override
  String get administrationMessaggeCustom53 => '— Top level —';

  @override
  String get administrationMessaggeCustom54 => 'Visible';

  @override
  String get administrationMessaggeCustom55 => 'Show on Mobile';

  @override
  String get administrationMessaggeCustom56 => 'Show on Desktop';

  @override
  String get administrationMessaggeCustom57 => 'Item updated';

  @override
  String get administrationMessaggeCustom58 => 'Item created';

  @override
  String get administrationMessaggeCustom59 => 'Translation updated';

  @override
  String get administrationMessaggeCustom60 => 'Translation created';

  @override
  String get administrationMessaggeCustom61 => 'Edit Translation';

  @override
  String get administrationMessaggeCustom62 => 'New Translation';

  @override
  String administrationMessaggeCustom63(Object label, Object route) {
    return '\"$label\" — $route';
  }

  @override
  String get administrationMessaggeCustom64 => 'Language';

  @override
  String get administrationMessaggeCustom65 => 'Select a language';

  @override
  String get administrationMessaggeCustom66 => 'Translated label';

  @override
  String administrationMessaggeCustom67(Object label) {
    return 'If left empty, the default label will be shown: \"$label\"';
  }

  @override
  String get administrationMessaggeCustom68 => 'Delete translation';

  @override
  String administrationMessaggeCustom69(Object locale, Object label) {
    return 'Do you want to delete the translation \"$locale\" (\"$label\")?';
  }

  @override
  String get administrationMessaggeCustom70 => 'Translation deleted';

  @override
  String get administrationMessaggeCustom71 => 'Translations';

  @override
  String get administrationMessaggeCustom72 =>
      'No translations configured (the default label will be used)';

  @override
  String administrationMessaggeCustom73(Object label) {
    return 'Default label (fallback): \"$label\"';
  }

  @override
  String get administrationMessaggeCustom74 => 'Delete permission';

  @override
  String get administrationMessaggeCustom75 => 'New Permission';

  @override
  String get administrationMessaggeCustom76 => 'Permissions';

  @override
  String get administrationMessaggeCustom77 =>
      'Permission codes and associated activities';

  @override
  String get administrationMessaggeCustom78 => 'No permissions found';

  @override
  String get administrationMessaggeCustom79 => 'Search code or activity';

  @override
  String get administrationMessaggeCustom80 => 'Permission Code';

  @override
  String get administrationMessaggeCustom81 => 'Activity';

  @override
  String get administrationMessaggeCustom82 => 'Actions';

  @override
  String administrationMessaggeCustom83(Object code) {
    return 'Do you want to delete \"$code\"?';
  }

  @override
  String get administrationMessaggeCustom84 => 'Permission deleted';

  @override
  String get administrationMessageCustom85 => 'Permission updated';

  @override
  String get administrationMessageCustom86 => 'Permission created';

  @override
  String get administrationMessageCustom87 => 'Edit Permission';

  @override
  String get administrationMessageCustom88 => 'Permission code definition';

  @override
  String get administrationMessageCustom89 =>
      'e.g. competition.read, boulder.write';

  @override
  String get administrationMessageCustom90 =>
      'Suggested format: resource.action';

  @override
  String get administrationMessageCustom91 => 'e.g. Read competitions list';

  @override
  String get administrationMessageCustom92 =>
      'Human-readable description of the permission';

  @override
  String administrationMessageCustom27(Object error) {
    return 'Error: $error';
  }

  @override
  String get administrationMessageCustom93 => 'Users';

  @override
  String get administrationMessageCustom94 =>
      'Assign roles to registered users';

  @override
  String get administrationMessageCustom95 => 'No users found';

  @override
  String get administrationMessageCustom96 => 'New User';

  @override
  String get administrationMessageCustom97 => 'Search by name or email';

  @override
  String get administrationMessageCustom98 => 'Roles';

  @override
  String get administrationMessageCustom99 => 'Name';

  @override
  String get administrationMessageCustom100 => 'Email';

  @override
  String get administrationMessageCustom101 => 'Created at';

  @override
  String get administrationMessageCustom102 => 'Password';

  @override
  String get administrationMessageCustom103 => 'Roles';

  @override
  String get administrationMessageCustom104 => 'Actions';

  @override
  String get administrationMessageCustom105 => 'Yes';

  @override
  String get administrationMessageCustom106 => 'No';

  @override
  String administrationMessageCustom107(Object error) {
    return 'Creation error: $error';
  }

  @override
  String administrationMessageCustom108(Object error) {
    return 'Deletion error: $error';
  }

  @override
  String get administrationMessageCustom109 => 'Delete User';

  @override
  String get administrationMessageCustom110 => 'Last name';

  @override
  String get administrationMessageCustom111 => 'Required';

  @override
  String get administrationMessageCustom112 => 'First name';

  @override
  String get administrationMessageCustom113 => 'Email';

  @override
  String get administrationMessageCustom114 => 'Email is required';

  @override
  String get administrationMessageCustom115 => 'Invalid email format';

  @override
  String get administrationMessageCustom116 => 'Create user';

  @override
  String get administrationMessageCustom117 => 'Confirm user deletion';

  @override
  String get administrationMessageCustom118 => 'Cancel';

  @override
  String get administrationMessageCustom119 => 'Delete';

  @override
  String get administrationMessageCustom120 => 'Roles updated';

  @override
  String get administrationMessageCustom121 => 'ASSIGNED ROLES';

  @override
  String get administrationMessageCustom122 => 'Save Roles';

  @override
  String get administrationMessageCustom123 => 'Roles';

  @override
  String get administrationMessageCustom124 => 'Manage application roles';

  @override
  String get administrationMessageCustom125 => 'No roles configured';

  @override
  String get administrationMessageCustom126 => 'New Role';

  @override
  String administrationMessageCustom127(Object error) {
    return 'Error loading roles: $error';
  }

  @override
  String get administrationMessageCustom128 => 'Delete role';

  @override
  String administrationMessageCustom129(Object name) {
    return 'Do you want to delete the role \"$name\"?\nAll users and associated menus will lose this role.';
  }

  @override
  String get administrationMessageCustom130 => 'Role deleted';

  @override
  String administrationMessageCustom131(Object error) {
    return 'Error deleting: $error';
  }

  @override
  String get administrationMessageCustom132 => 'Code';

  @override
  String get administrationMessageCustom133 => 'Name';

  @override
  String get administrationMessageCustom134 => 'Actions';

  @override
  String get administrationMessageCustom135 => 'Role updated';

  @override
  String get administrationMessageCustom136 => 'Role created';

  @override
  String get administrationMessageCustom137 => 'Edit Role';

  @override
  String get administrationMessageCustom138 => 'New Role';

  @override
  String get administrationMessageCustom139 => 'Application role data';

  @override
  String get administrationMessageCustom140 => 'e.g. admin, athlete, judge';

  @override
  String get administrationMessageCustom141 =>
      'Unique identifier, lowercase letters and underscore only';

  @override
  String get administrationMessageCustom142 =>
      'Only lowercase letters and underscore are allowed';

  @override
  String get administrationMessageCustom143 =>
      'e.g. Administrator, Athlete, Judge';

  @override
  String administrationMessageCustom144(Object name) {
    return 'Manage role: $name';
  }

  @override
  String administrationMessageCustom145(Object code) {
    return 'Code: $code';
  }

  @override
  String get administrationMessageCustom146 => 'Permissions';

  @override
  String get administrationMessageCustom147 => 'Menu';

  @override
  String administrationMessageCustom148(Object error) {
    return 'Error loading: $error';
  }

  @override
  String get administrationMessageCustom149 => 'Permissions saved';

  @override
  String administrationMessageCustom150(Object error) {
    return 'Error saving permissions: $error';
  }

  @override
  String get administrationMessageCustom151 => 'Menus saved';

  @override
  String administrationMessageCustom152(Object error) {
    return 'Error saving menus: $error';
  }

  @override
  String get administrationMessageCustom153 => 'Save Permissions';

  @override
  String get administrationMessageCustom154 => 'Save Menus';

  @override
  String get administrationMessageCustom155 => 'Search competitions, athletes…';

  @override
  String administrationMessageCustom156(Object query) {
    return 'No results for \"$query\"';
  }

  @override
  String get administrationMessageCustom157 => 'Dashboard';

  @override
  String get administrationMessageCustom158 => 'Competition overview';

  @override
  String get administrationMessageCustom159 => 'Refresh';

  @override
  String get administrationMessageCustom160 => 'Error loading data';

  @override
  String get administrationMessageCustom161 => 'Retry';

  @override
  String get administrationMessageCustom162 => 'Competitions';

  @override
  String get administrationMessageCustom163 => 'Athletes';

  @override
  String get administrationMessageCustom164 => 'Boulders';

  @override
  String get administrationMessageCustom165 => 'Ascents';

  @override
  String get administrationMessageCustom166 => 'Competition';

  @override
  String get administrationMessageCustom167 => 'Athlete';

  @override
  String get administrationMessageCustom168 => 'Boulder';

  @override
  String get administrationMessageCustom169 => 'Ascent';

  @override
  String get importMessageCustom1 => 'Import CSV details';

  @override
  String importMessageCustom3(Object total) {
    return 'Total $total';
  }

  @override
  String importMessageCustom4(Object inserted) {
    return 'Inserted $inserted';
  }

  @override
  String importMessageCustom5(Object discarded) {
    return 'Discarded $discarded';
  }

  @override
  String get importMessageCustom6 => 'Show only discarded';

  @override
  String get importMessageCustom7 => 'No rows found';

  @override
  String get importMessageCustom8 => 'Inserted';

  @override
  String get importMessageCustom9 => 'Discarded';

  @override
  String importMessageCustom10(Object number) {
    return 'Row $number';
  }

  @override
  String get importMessageCustom11 => 'CSV row';

  @override
  String get importMessageCustom12 => 'Discard reason';

  @override
  String get importMessageCustom13 => 'CSV Imports';

  @override
  String get importMessageCustom14 => 'No import found';

  @override
  String get importMessageCustom15 => 'Import date';

  @override
  String get importMessageCustom16 => 'Competition';

  @override
  String get importMessageCustom17 => 'File';

  @override
  String get importMessageCustom18 => 'Total';

  @override
  String get importMessageCustom19 => 'Inserted';

  @override
  String get importMessageCustom20 => 'Discarded';

  @override
  String get importMessageCustom21 => 'Status';

  @override
  String get importMessageCustom22 => 'Detail';

  @override
  String rankingMessageCustom1(Object competition) {
    return 'Final ranking - $competition';
  }

  @override
  String get rankingMessageCustom2 => 'Export PDF';

  @override
  String get rankingMessageCustom3 => 'Search bib, last name, first name...';

  @override
  String get rankingMessageCustom4 => 'No athletes in ranking';

  @override
  String get rankingMessageCustom5 => 'Male ranking';

  @override
  String get rankingMessageCustom6 => 'Female ranking';

  @override
  String get rankingMessageCustom7 => 'Overall ranking';

  @override
  String rankingMessageCustom8(Object attempts) {
    return 'Top ($attempts)';
  }

  @override
  String rankingMessageCustom9(Object attempts) {
    return 'Zone ($attempts)';
  }

  @override
  String rankingMessageCustom10(Object error) {
    return 'Error loading ranking: $error';
  }

  @override
  String rankingMessageCustom11(Object error) {
    return 'Error exporting PDF: $error';
  }

  @override
  String rankingMessageCustom12(Object error) {
    return 'Update error: $error';
  }

  @override
  String get rankingMessageCustom13 => 'Rankings';

  @override
  String get rankingMessageCustom14 => 'Manage rankings';

  @override
  String get rankingMessageCustom15 => 'Search competition';

  @override
  String get rankingMessageCustom16 => 'Only open';

  @override
  String get rankingMessageCustom17 => 'No competitions found';

  @override
  String get rankingMessageCustom18 => 'Qualifications ranking';

  @override
  String get rankingMessageCustom19 => 'Final ranking';

  @override
  String get rankingMessageCustom20 => 'Top & Zone ranking';

  @override
  String get rankingMessageCustom21 => 'Description';

  @override
  String get rankingMessageCustom22 => 'Competition date';

  @override
  String get rankingMessageCustom23 => 'Status';

  @override
  String get rankingMessageCustom24 => 'Qualifications';

  @override
  String get rankingMessageCustom25 => 'Final';

  @override
  String get rankingMessageCustom26 => 'Top & Zone';

  @override
  String get rankingMessageCustom27 => 'Tap to reopen competition';

  @override
  String get rankingMessageCustom28 => 'Tap to close competition';

  @override
  String get rankingMessageCustom29 => 'Closed';

  @override
  String get rankingMessageCustom30 => 'Open';

  @override
  String rankingMessageCustom31(Object competition) {
    return 'Qualifications ranking - $competition';
  }

  @override
  String get rankingMessageCustom32 => 'Top';

  @override
  String get rankingMessageCustom33 => 'points';

  @override
  String rankingMessageCustom34(Object competition) {
    return 'Top & Zone ranking - $competition';
  }

  @override
  String get rankingMessageCustom35 => 'Male ranking';

  @override
  String get rankingMessageCustom36 => 'Female ranking';

  @override
  String get rankingMessageCustom37 => 'Overall ranking';

  @override
  String get rankingMessageCustom38 => 'Athletes';

  @override
  String get rankingMessageCustom39 => 'Finalists';

  @override
  String get rankingMessageCustom40 => 'No athletes in this category';

  @override
  String rankingMessageCustom41(Object nr) {
    return 'Green bib = athlete qualified to final (first $nr)';
  }

  @override
  String get rankingMessageCustom42 => 'Boulder Competition Management';

  @override
  String rankingMessageCustom43(Object date) {
    return 'Generated on $date';
  }

  @override
  String rankingMessageCustom44(Object page, Object count) {
    return 'Page $page of $count';
  }

  @override
  String get rankingMessageCustom45 => '#';

  @override
  String get rankingMessageCustom46 => 'Bib';

  @override
  String get rankingMessageCustom47 => 'Last name · First name';

  @override
  String get rankingMessageCustom48 => 'Sex';

  @override
  String get rankingMessageCustom49 => 'Club';

  @override
  String get rankingMessageCustom51 => 'Attempts Top';

  @override
  String get rankingMessageCustom52 => 'Zones';

  @override
  String get rankingMessageCustom53 => 'Attempts Zone';

  @override
  String get rankingMessageCustom54 => '1st place';

  @override
  String get rankingMessageCustom55 => '2nd place';

  @override
  String get rankingMessageCustom56 => '3rd place';

  @override
  String get rankingMessageCustom57 => 'Male';

  @override
  String get rankingMessageCustom58 => 'Female';

  @override
  String get emailMessageCustom1 => 'Email templates';

  @override
  String get emailMessageCustom2 => 'Refresh';

  @override
  String get emailMessageCustom3 => 'New template';

  @override
  String emailMessageCustom4(Object error) {
    return 'Unable to open template: $error';
  }

  @override
  String emailMessageCustom5(Object error) {
    return 'Unable to create draft: $error';
  }

  @override
  String emailMessageCustom6(Object error) {
    return 'Error loading: $error';
  }

  @override
  String get emailMessageCustom7 =>
      'You haven\'t created any email templates yet.';

  @override
  String get emailMessageCustom8 => 'Cancel';

  @override
  String get emailMessageCustom9 => 'Create draft';

  @override
  String get emailMessageCustom11 => 'Code, e.g. WELCOME';

  @override
  String get emailMessageCustom12 => 'Use uppercase letters, numbers and _.';

  @override
  String get emailMessageCustom13 => 'Language, e.g. it or en-US';

  @override
  String get emailMessageCustom14 => 'Invalid language format.';

  @override
  String get emailMessageCustom15 => 'Internal description';

  @override
  String get emailMessageCustom16 => 'No subject';

  @override
  String get emailMessageCustom18 => 'Active';

  @override
  String get emailMessageCustom19 => 'Draft';

  @override
  String get emailMessageCustom20 => 'Unknown';

  @override
  String emailMessageCustom21(Object code, Object language, Object version) {
    return '$code · $language · v$version';
  }

  @override
  String get emailMessageCustom22 => 'Save draft';

  @override
  String get emailMessageCustom23 => 'Publish';

  @override
  String get emailMessageCustom24 => 'Published version';

  @override
  String get emailMessageCustom25 =>
      'Saving will automatically create a new draft.';

  @override
  String get emailMessageCustom26 => 'Email subject';

  @override
  String get emailMessageCustom27 => 'Subject is required.';

  @override
  String get emailMessageCustom28 => 'Internal description';

  @override
  String get emailMessageCustom29 => 'Dynamic variables';

  @override
  String get emailMessageCustom30 => 'Add';

  @override
  String get emailMessageCustom31 =>
      'No variables. You can still write a static email.';

  @override
  String get emailMessageCustom32 => 'Email body';

  @override
  String get emailMessageCustom33 => 'Upload image';

  @override
  String get emailMessageCustom34 => 'Write the email content…';

  @override
  String emailMessageCustom35(Object token) {
    return 'Variables are inserted in the text as $token. To use one, first add it to the template from the Variables panel by choosing it from the catalog.';
  }

  @override
  String emailMessageCustom36(Object version) {
    return 'Draft v$version saved.';
  }

  @override
  String get emailMessageCustom37 => 'Publish version';

  @override
  String get emailMessageCustom38 =>
      'The previous active version for this language will be archived. Do you also want to set this language as default?';

  @override
  String get emailMessageCustom39 => 'No';

  @override
  String get emailMessageCustom40 => 'Yes, publish';

  @override
  String get emailMessageCustom41 =>
      'Save first: a new draft will be created to associate the image with.';

  @override
  String get emailMessageCustom42 =>
      'Image uploaded and inserted into the editor.';

  @override
  String emailMessageCustom43(Object error) {
    return 'Operation failed: $error';
  }

  @override
  String emailMessageCustom44(Object list) {
    return 'Undeclared variables: $list';
  }

  @override
  String get emailMessageCustom45 => 'This variable is already present.';

  @override
  String get emailMessageCustom46 => 'New variable';

  @override
  String get emailMessageCustom47 => 'Edit variable';

  @override
  String get emailMessageCustom50 => 'Label';

  @override
  String get emailMessageCustom51 => 'Label is required.';

  @override
  String get emailMessageCustom52 => 'Type';

  @override
  String get emailMessageCustom59 => 'Required';

  @override
  String get emailMessageCustom60 => 'Default value';

  @override
  String get emailMessageCustom61 => 'Preview value';

  @override
  String get emailMessageCustom62 => 'Description';

  @override
  String get emailMessageCustom63 => 'Confirm';

  @override
  String get emailMessageCustom17 => 'Default';

  @override
  String get emailMessageCustom64 => 'Archived';

  @override
  String get athleteMessageCustom1 => 'Activation failed: invalid credentials';

  @override
  String get athleteMessageCustom2 => 'Athlete Boulder';

  @override
  String get athleteMessageCustom3 => 'Logout';

  @override
  String get athleteMessageCustom4 =>
      'No menu items configured for your profile. Contact the event organizers.';

  @override
  String get athleteMessageCustom5 => 'Boulder registration';

  @override
  String get athleteMessageCustom6 => 'Competition registration';

  @override
  String get athleteMessageCustom7 => 'Competition check-in';

  @override
  String get athleteMessageCustom8 => 'Coming soon';

  @override
  String get athleteMessageCustom9 => 'Good morning';

  @override
  String get athleteMessageCustom10 => 'Good afternoon';

  @override
  String get athleteMessageCustom11 => 'Good evening';

  @override
  String get athleteMessageCustom12 => 'Athlete registration';

  @override
  String get athleteMessageCustom13 => 'Create your account to participate';

  @override
  String get athleteMessageCustom14 => 'Family name';

  @override
  String get athleteMessageCustom15 => 'Given name';

  @override
  String get athleteMessageCustom16 => 'Email';

  @override
  String get athleteMessageCustom17 => 'Required';

  @override
  String get athleteMessageCustom18 => 'Email is required';

  @override
  String get athleteMessageCustom19 => 'Invalid email format';

  @override
  String get athleteMessageCustom20 => 'User already registered';

  @override
  String get athleteMessageCustom21 => 'Registration completed';

  @override
  String get athleteMessageCustom22 =>
      'Your account has been created successfully. Check your email for the initial password.';

  @override
  String get athleteMessageCustom23 => 'OK';

  @override
  String get athleteMessageCustom24 => 'REGISTER';

  @override
  String get athleteMessageCustom25 => 'Already have an account? Sign in';

  @override
  String athleteMessageCustom26(Object error) {
    return 'Registration error: $error';
  }

  @override
  String get athleteMessageCustom27 => 'Boulder Competition';

  @override
  String get athleteMessageCustom28 => 'Athlete sign in';

  @override
  String get athleteMessageCustom29 => 'Email';

  @override
  String get athleteMessageCustom30 => 'Password';

  @override
  String get athleteMessageCustom31 => 'LOGIN';

  @override
  String get athleteMessageCustom32 => 'Change password';

  @override
  String get athleteMessageCustom33 => 'Don\'t have an account? Register';

  @override
  String athleteMessageCustom34(Object error) {
    return 'Login error: $error';
  }

  @override
  String get athleteMessageCustom35 => 'Change password';

  @override
  String get athleteMessageCustom36 => 'Set a new password';

  @override
  String get athleteMessageCustom37 => 'Current password';

  @override
  String get athleteMessageCustom38 => 'New password';

  @override
  String get athleteMessageCustom39 => 'Confirm password';

  @override
  String get athleteMessageCustom40 => 'SAVE PASSWORD';

  @override
  String get athleteMessageCustom41 => 'Enter email';

  @override
  String get athleteMessageCustom42 => 'Enter current password';

  @override
  String get athleteMessageCustom43 =>
      'New password must be at least 8 characters';

  @override
  String get athleteMessageCustom44 => 'Passwords do not match';

  @override
  String get athleteMessageCustom46 => 'Password changed successfully';

  @override
  String get athleteMessageCustom47 => 'User not authenticated';

  @override
  String athleteMessageCustom48(Object error) {
    return 'Password change error: $error';
  }

  @override
  String athleteMessageCustom49(Object error) {
    return 'Error loading data: $error';
  }

  @override
  String get athleteMessageCustom50 =>
      'No competitions with open registrations at the moment';

  @override
  String get athleteMessageCustom51 =>
      'Registration already present, check your email inbox';

  @override
  String get athleteMessageCustom52 =>
      'Maximum number of registrations reached for this competition';

  @override
  String get athleteMessageCustom53 => 'Select a turn';

  @override
  String get athleteMessageCustom54 =>
      'First turn is full, please choose another option';

  @override
  String get athleteMessageCustom55 =>
      'Second turn is full, please choose another option';

  @override
  String athleteMessageCustom56(Object error) {
    return 'Error: $error';
  }

  @override
  String get athleteMessageCustom57 => 'Registration completed';

  @override
  String get athleteMessageCustom58 =>
      'Your registration has been recorded. You will receive a confirmation email.';

  @override
  String get athleteMessageCustom59 => 'Back to home';

  @override
  String athleteMessageCustom60(Object competition, Object date) {
    return '$competition · Date: $date';
  }

  @override
  String get athleteMessageCustom61 => 'Competition registration';

  @override
  String get athleteMessageCustom63 => 'Family name';

  @override
  String get athleteMessageCustom64 => 'Given name';

  @override
  String get athleteMessageCustom65 => 'Email';

  @override
  String get athleteMessageCustom66 => 'Date of birth';

  @override
  String get athleteMessageCustom67 => 'Sex';

  @override
  String get athleteMessageCustom68 => 'Club (optional)';

  @override
  String get athleteMessageCustom69 => 'Bib';

  @override
  String get athleteMessageCustom71 => 'First turn';

  @override
  String get athleteMessageCustom72 => 'Second turn';

  @override
  String get athleteMessageCustom73 =>
      'Turn management not active for this competition';

  @override
  String get athleteMessageCustom74 => 'Turn full';

  @override
  String get athleteMessageCustom75 => 'Create registration';

  @override
  String get athleteMessageCustom76 => 'Competition';

  @override
  String get athleteMessageCustom77 => 'Date';

  @override
  String get athleteMessageCustom78 => 'Turn';

  @override
  String get athleteMessageCustom79 => 'Competition check-in';

  @override
  String get athleteMessageCustom80 =>
      'Tap the icon in the top-left to perform check-in';

  @override
  String get athleteMessageCustom81 =>
      'No competitions in progress at the moment';

  @override
  String get athleteMessageCustom82 => 'Boulder registration';

  @override
  String get athleteMessageCustom83 =>
      'Competition closed or athlete not checked-in';

  @override
  String get athleteMessageCustom84 => 'My boulders';

  @override
  String get athleteMessageCustom85 => 'Register boulder (scan QR)';

  @override
  String get athleteMessageCustom86 => 'Competition';

  @override
  String get athleteMessageCustom87 => 'All';

  @override
  String get athleteMessageCustom88 => 'To do';

  @override
  String get athleteMessageCustom89 => 'Done';

  @override
  String athleteMessageCustom90(Object difficulty) {
    return 'Difficulty $difficulty';
  }

  @override
  String get athleteMessageCustom92 => 'Done';

  @override
  String get athleteMessageCustom93 => 'To do';

  @override
  String get athleteMessageCustom94 => 'Mark as done';

  @override
  String get athleteMessageCustom95 => 'Undo';

  @override
  String get athleteMessageCustom96 => 'QR code not valid for this app';

  @override
  String get athleteMessageCustom97 => 'Boulder registered';

  @override
  String get athleteMessageCustom98 => 'Attention';

  @override
  String get athleteMessageCustom99 => 'OK';

  @override
  String get athleteMessageCustom100 => 'Register boulder';

  @override
  String get athleteMessageCustom101 => 'Verifying...';

  @override
  String get athleteMessageCustom102 =>
      'Point the camera at the QR below the boulder';

  @override
  String get athleteMessageCustom103 => 'Camera not available';

  @override
  String get athleteMessageCustom104 =>
      'The iOS Simulator doesn\'t have a real camera. This feature requires a physical device to scan the boulder QR code.';

  @override
  String get athleteMessageCustom105 => 'Go back';

  @override
  String get athleteMessageCustom106 => 'Check-in completed';

  @override
  String get athleteMessageCustom107 =>
      'Point the camera at the competition QR';

  @override
  String get athleteMessageCustom108 =>
      'To perform check-in you need a device with a camera.';

  @override
  String get competitionMessageCustom40 =>
      'Do you want to create categories from a template?';

  @override
  String get competitionMessageCustom41 => 'Category template';

  @override
  String get competitionMessageCustom42 => 'Select a category template';

  @override
  String get athleteMessageCustom109 =>
      'Unable to determine the athlete category.';

  @override
  String get athleteMessageCustom110 =>
      'No category available for the athlete\'s age and gender.';

  @override
  String get rankingMessageCustom59 => 'General';

  @override
  String get rankingMessageCustom60 => 'Categories';

  @override
  String get administrationMessageCustom170 => 'Categories';

  @override
  String get administrationMessageCustom171 => 'Manage category templates';

  @override
  String get categoryTemplateMessageCustom1 => 'Category templates';

  @override
  String get categoryTemplateMessageCustom2 => 'Refresh';

  @override
  String get categoryTemplateMessageCustom3 => 'New template';

  @override
  String categoryTemplateMessageCustom4(Object error) {
    return 'Loading error: $error';
  }

  @override
  String get categoryTemplateMessageCustom5 =>
      'You have not created any category templates yet.';

  @override
  String get categoryTemplateMessageCustom6 => 'Category name';

  @override
  String get categoryTemplateMessageCustom7 => 'The name is required.';

  @override
  String get categoryTemplateMessageCustom8 => 'Cancel';

  @override
  String get categoryTemplateMessageCustom9 => 'Create';

  @override
  String get categoryTemplateMessageCustom10 => 'Edit template';

  @override
  String get categoryTemplateMessageCustom11 => 'Save';

  @override
  String get categoryTemplateMessageCustom12 => 'Template created.';

  @override
  String categoryTemplateMessageCustom13(Object error) {
    return 'Unable to create the template: $error';
  }

  @override
  String get categoryTemplateMessageCustom14 => 'Template updated.';

  @override
  String categoryTemplateMessageCustom15(Object error) {
    return 'Unable to update the template: $error';
  }

  @override
  String get categoryTemplateMessageCustom16 => 'Delete template';

  @override
  String categoryTemplateMessageCustom17(Object nome) {
    return 'Do you want to delete the \"$nome\" template?';
  }

  @override
  String get categoryTemplateMessageCustom18 => 'Delete';

  @override
  String get categoryTemplateMessageCustom19 => 'Template deleted.';

  @override
  String categoryTemplateMessageCustom20(Object error) {
    return 'Unable to delete the template: $error';
  }

  @override
  String categoryTemplateMessageCustom21(Object data) {
    return 'Updated on $data';
  }

  @override
  String get categoryTemplateMessageCustom22 => 'Edit template';

  @override
  String get categoryTemplateMessageCustom23 => 'Delete template';

  @override
  String get categoryTemplateMessageCustom24 => 'Manage categories';

  @override
  String categoryTemplateMessageCustom25(Object nomeTemplate) {
    return 'Categories - $nomeTemplate';
  }

  @override
  String get categoryTemplateMessageCustom26 => 'Refresh';

  @override
  String get categoryTemplateMessageCustom27 => 'New category';

  @override
  String categoryTemplateMessageCustom28(Object error) {
    return 'Loading error: $error';
  }

  @override
  String get categoryTemplateMessageCustom29 =>
      'There are no categories in this template.';

  @override
  String get categoryTemplateMessageCustom30 => 'Sex';

  @override
  String get categoryTemplateMessageCustom31 => 'Age';

  @override
  String get categoryTemplateMessageCustom32 => 'Cancel';

  @override
  String get categoryTemplateMessageCustom33 => 'Edit category';

  @override
  String get categoryTemplateMessageCustom34 => 'Delete category';

  @override
  String categoryTemplateMessageCustom35(Object nome) {
    return 'Do you want to delete the \"$nome\" category?';
  }

  @override
  String get categoryTemplateMessageCustom36 => 'Delete';

  @override
  String get categoryTemplateMessageCustom37 => 'Category deleted.';

  @override
  String categoryTemplateMessageCustom38(Object error) {
    return 'Unable to delete the category: $error';
  }

  @override
  String get categoryTemplateMessageCustom39 => 'Male';

  @override
  String get categoryTemplateMessageCustom40 => 'Female';

  @override
  String get categoryTemplateMessageCustom41 => 'Duplicate template';

  @override
  String get categoryTemplateMessageCustom42 => 'Template duplicated.';

  @override
  String categoryTemplateMessageCustom43(Object error) {
    return 'Unable to duplicate the template: $error';
  }

  @override
  String get categoryTemplateMessageCustom44 => 'Male';

  @override
  String get categoryTemplateMessageCustom45 => 'Female';

  @override
  String get categoryTemplateMessageCustom46 => 'Name';

  @override
  String get categoryTemplateMessageCustom47 => 'Sex';

  @override
  String get categoryTemplateMessageCustom48 => 'Age min';

  @override
  String get categoryTemplateMessageCustom49 => 'Age max';

  @override
  String get categoryTemplateMessageCustom50 => 'Order';

  @override
  String get categoryTemplateMessageCustom51 => 'Required';

  @override
  String get categoryTemplateMessageCustom52 =>
      'You don\'t have permission to modify categories';

  @override
  String get categoryTemplateMessageCustom53 =>
      'Age overlaps with another category';

  @override
  String get categoryTemplateMessageCustom54 =>
      'Minimum age must be less than or equal to maximum age';

  @override
  String get categoryTemplateMessageCustom55 => 'New category';

  @override
  String get categoryTemplateMessageCustom56 => 'Edit category';

  @override
  String get categoryTemplateMessageCustom57 => 'Create';

  @override
  String get categoryTemplateMessageCustom58 => 'Update';

  @override
  String get registrationMessageCustom42 => 'Send Welcome Email';

  @override
  String get registrationMessageCustom43 =>
      'Do you want to send welcome emails to the athletes?';

  @override
  String get registrationMessageCustom44 => 'Yes';

  @override
  String get registrationMessageCustom45 => 'No';

  @override
  String get permissionDeniedTitle => 'Permission Denied';

  @override
  String get permissionDeniedMessage =>
      'You do not have permission to perform this action';

  @override
  String get permissionOk => 'OK';

  @override
  String get registrationMessageCustom46 => 'Delete Registration';

  @override
  String registrationMessageCustom47(
    Object cognome,
    Object nome,
    Object competitionName,
  ) {
    return 'Delete $cognome $nome from the registration for the competition $competitionName?';
  }

  @override
  String get boulderMessageCustom37 => 'Delete Boulder';

  @override
  String boulderMessageCustom38(Object numero) {
    return 'Are you sure you want to delete boulder $numero?';
  }

  @override
  String get boulderMessageCustom39 =>
      'Unable to delete: there are recorded ascents associated with this boulder...';

  @override
  String get rankingMessageCustom61 =>
      'You do not have permission to change the status';

  @override
  String get categoryMessageCustom16 =>
      'Unable to delete: there are registered ascents associated with this category...';

  @override
  String get categoryMessageCustom17 => 'Delete Category';

  @override
  String get categoryMessageCustom18 =>
      'Are you sure you want to delete this category?';

  @override
  String statisticsMessageCustom1(String competition) {
    return 'Statistics - $competition';
  }

  @override
  String get statisticsMessageCustom2 => 'Athletes';

  @override
  String get statisticsMessageCustom3 => 'Boulders';

  @override
  String get statisticsMessageCustom4 => 'Categories';

  @override
  String get statisticsMessageCustom5 => 'Data not yet available';

  @override
  String statisticsMessageCustom6(String error) {
    return 'Error loading statistics: $error';
  }

  @override
  String get statisticsMessageCustom7 => 'Registrations';

  @override
  String get statisticsMessageCustom8 => 'Total registered athletes';

  @override
  String get statisticsMessageCustom9 => 'Total participants';

  @override
  String get statisticsMessageCustom10 => 'Registered males';

  @override
  String get statisticsMessageCustom11 => 'Registered females';

  @override
  String get statisticsMessageCustom12 => 'Male participants';

  @override
  String get statisticsMessageCustom13 => 'Female participants';

  @override
  String get statisticsMessageCustom14 => 'Registration sources';

  @override
  String get statisticsMessageCustom15 => 'Administrator';

  @override
  String get statisticsMessageCustom16 => 'Athlete';

  @override
  String get statisticsMessageCustom17 => 'Import';

  @override
  String get statisticsMessageCustom18 => 'Demographic records';

  @override
  String get statisticsMessageCustom19 => 'Youngest athlete (M)';

  @override
  String get statisticsMessageCustom20 => 'Youngest athlete (F)';

  @override
  String get statisticsMessageCustom21 => 'Oldest athlete (M)';

  @override
  String get statisticsMessageCustom22 => 'Oldest athlete (F)';

  @override
  String get statisticsMessageCustom23 => 'Bib number';

  @override
  String get statisticsMessageCustom24 => 'Club';

  @override
  String get statisticsMessageCustom25 => 'Date of birth';

  @override
  String get statisticsMessageCustom26 => 'No data available';

  @override
  String get statisticsMessageCustom27 =>
      'No statistics available for this competition';

  @override
  String get statisticsMessageCustom28 => 'Boulder Overview';

  @override
  String get statisticsMessageCustom29 => 'Total Boulders';

  @override
  String get statisticsMessageCustom30 => 'Final Boulders';

  @override
  String get statisticsMessageCustom31 => 'Boulder Details';

  @override
  String statisticsMessageCustom32(int numero) {
    return 'Boulder No. $numero';
  }

  @override
  String get statisticsMessageCustom33 => 'Final';

  @override
  String get statisticsMessageCustom34 => 'Qualification';

  @override
  String get statisticsMessageCustom35 => 'Difficulty';

  @override
  String get statisticsMessageCustom36 => 'Color';

  @override
  String get statisticsMessageCustom37 => 'Total Ascents';

  @override
  String get statisticsMessageCustom38 => 'Male Ascents';

  @override
  String get statisticsMessageCustom39 => 'Female Ascents';

  @override
  String get statisticsMessageCustom40 => 'Theoretical Value';

  @override
  String get statisticsMessageCustom41 => 'Current Value';

  @override
  String statisticsMessageCustom42(String error) {
    return 'Error loading boulder statistics: $error';
  }

  @override
  String get statisticsMessageCustom43 => 'Categories Overview';

  @override
  String get statisticsMessageCustom44 => 'Total Categories';

  @override
  String get statisticsMessageCustom45 => 'Total Registered Athletes';

  @override
  String get statisticsMessageCustom46 => 'Total Participants';

  @override
  String get statisticsMessageCustom47 => 'Category Details';

  @override
  String get statisticsMessageCustom48 => 'Registered Athletes';

  @override
  String get statisticsMessageCustom49 => 'Participants';

  @override
  String get statisticsMessageCustom50 => 'Empty';

  @override
  String statisticsMessageCustom51(String error) {
    return 'Error loading category statistics: $error';
  }

  @override
  String get athleteMessageCustom111 => 'My Competitions';

  @override
  String get athleteMessageCustom112 => 'No competitions found';

  @override
  String get athleteMessageCustom113 => 'Competition Open';

  @override
  String get athleteMessageCustom114 => 'Competition Closed';

  @override
  String athleteMessageCustom115(int completed, int total) {
    return '$completed/$total boulders completed';
  }

  @override
  String get athleteMessageCustom116 => 'Statistics Details';

  @override
  String get athleteMessageCustom117 => 'Statistics Details';

  @override
  String get athleteMessageCustom118 => 'Statistics not available';

  @override
  String get athleteMessageCustom119 => 'Overall Ranking';

  @override
  String get athleteMessageCustom120 => 'Gender Ranking';

  @override
  String get athleteMessageCustom121 => 'Category Ranking';

  @override
  String get athleteMessageCustom122 => 'Completed Boulders';

  @override
  String get athleteMessageCustom123 => 'No boulders completed';

  @override
  String athleteMessageCustom124(int count) {
    return '$count completed';
  }

  @override
  String get administrationMessageLastAdminBlocked =>
      'Operation blocked: at least one administrator must exist in the system';

  @override
  String get administrationMessageCustom172 =>
      'This user cannot be deleted: it is the only administrator in the system.';

  @override
  String get notificationMessageCustom1 => 'Competition Ended';

  @override
  String get notificationMessageCustom2 =>
      'The competition has ended. It is no longer possible to record boulders.';

  @override
  String get notificationMessageCustom3 => 'GOT IT';

  @override
  String get notificationMessageCustom4 => 'Competition Open';

  @override
  String get notificationMessageCustom5 =>
      'Your competition has started. You can now start recording boulders.';

  @override
  String get notificationMessageCustom6 => 'OPEN COMPETITION';

  @override
  String get notificationMessageCustom7 => 'Competition open';

  @override
  String get notificationMessageCustom8 =>
      'The competition is open. You can record boulders.';

  @override
  String get notificationMessageCustom9 => 'Competition closed';

  @override
  String get notificationMessageCustom10 =>
      'The competition has ended. Boulders can no longer be recorded.';

  @override
  String get notificationMessageCustom11 => 'Qualified athlete';

  @override
  String get notificationMessageCustom12 => 'You qualified for the final.';

  @override
  String get notificationMessageCustom13 => 'No open competition found.';

  @override
  String get notificationMessageCustom14 =>
      'There are no recipients for this notification.';

  @override
  String get notificationMessageCustom15 => 'Confirm sending';

  @override
  String notificationMessageCustom16(Object count) {
    return 'Send the notification to $count athletes?';
  }

  @override
  String get notificationMessageCustom17 => 'Send';

  @override
  String notificationMessageCustom18(Object count) {
    return 'Sent: $count.';
  }

  @override
  String notificationMessageCustom19(Object error) {
    return 'Error while sending: $error';
  }

  @override
  String get notificationMessageCustom20 => 'Competition notifications';

  @override
  String get notificationMessageCustom21 => 'Registered athletes';

  @override
  String get notificationMessageCustom22 => 'Finalists';

  @override
  String get notificationMessageCustom23 => 'Competition open';

  @override
  String get notificationMessageCustom24 => 'Competition closed';

  @override
  String get notificationMessageCustom25 => 'Finalist athletes';

  @override
  String get notificationMessageCustom26 => 'Title';

  @override
  String get notificationMessageCustom27 => 'Message';

  @override
  String notificationMessageCustom28(Object count) {
    return 'Recipients: $count';
  }

  @override
  String get notificationMessageCustom29 => 'Qualified for the final';

  @override
  String get notificationMessageCustom30 => 'You qualified for the final.';

  @override
  String get notificationMessageCustom31 => 'Select a turn.';

  @override
  String get notificationMessageCustom32 => 'First turn';

  @override
  String get notificationMessageCustom33 => 'Second turn';

  @override
  String get rankingMessageCustom62 => 'Start auto-refresh (TV mode)';

  @override
  String get rankingMessageCustom63 => 'Stop auto-refresh';

  @override
  String get rankingMessageCustom64 => 'LIVE';

  @override
  String get rankingMessageCustom65 => 'Refresh interval';

  @override
  String rankingMessageCustom67(int seconds) {
    return '$seconds seconds';
  }

  @override
  String get loginMessageCustom1 => 'Boulder Competition';

  @override
  String get loginMessageCustom2 => 'Email';

  @override
  String get loginMessageCustom3 => 'Password';

  @override
  String get loginMessageCustom4 => 'LOGIN';

  @override
  String get loginMessageCustom5 => 'Change password';

  @override
  String get loginMessageCustom6 => 'Enter your current password';

  @override
  String get loginMessageCustom7 =>
      'The new password must be at least 8 characters long';

  @override
  String get loginMessageCustom8 => 'Passwords do not match';

  @override
  String get loginMessageCustom9 => 'User not authenticated';

  @override
  String get loginMessageCustom10 => 'Password changed successfully';

  @override
  String get loginMessageCustom11 => 'Set a new password';

  @override
  String get loginMessageCustom12 => 'Current password';

  @override
  String get loginMessageCustom13 => 'New password';

  @override
  String get loginMessageCustom14 => 'Minimum 8 characters';

  @override
  String get loginMessageCustom15 => 'Confirm password';

  @override
  String get loginMessageCustom16 => 'SAVE PASSWORD';

  @override
  String get loginMessageCustom17 => 'Device activation';

  @override
  String get loginMessageCustom18 => 'Client code';

  @override
  String get loginMessageCustom19 => 'Activate';

  @override
  String get liberatoriaMode => 'Modalità liberatoria';

  @override
  String get liberatoriaModeNone => 'Nessuna';

  @override
  String get liberatoriaModePaper => 'Cartacea (stampa e archivio fisico)';

  @override
  String get liberatoriaModeDigital => 'Digitale (firma su tablet)';

  @override
  String get liberatoriaText => 'Testo della liberatoria';

  @override
  String get liberatoriaImportTxt => 'Importa da .txt';

  @override
  String get liberatoriaPreview => 'Anteprima';

  @override
  String get liberatoriaTextRequired => 'Inserisci il testo della liberatoria';

  @override
  String get liberatoriaUnknownPlaceholders => 'Segnaposto non riconosciuti:';

  @override
  String get commonClose => 'Close';

  @override
  String get liberatoriaLogos => 'Logos (max 4, PNG or JPG, 1 MB each)';

  @override
  String get liberatoriaAddLogo => 'Add logo';

  @override
  String get liberatoriaLogoMax => 'You can add up to 4 logos';

  @override
  String get liberatoriaLogoTooBig => 'The file exceeds 1 MB';

  @override
  String get liberatoriaLogoInvalid => 'Invalid format: use PNG or JPG';

  @override
  String get liberatoriaLegend => 'Waiver';

  @override
  String get liberatoriaTooltipNone =>
      'No waiver required for this competition';

  @override
  String get liberatoriaTooltipNoTemplate => 'Waiver template missing';

  @override
  String get liberatoriaTooltipNoPermission =>
      'You don\'t have permission to manage waivers';

  @override
  String get liberatoriaTooltipToDo => 'Waiver to be signed';

  @override
  String get liberatoriaTooltipPrinted => 'Waiver printed, awaiting delivery';

  @override
  String get liberatoriaTooltipDone => 'Waiver received';

  @override
  String get liberatoriaPaperHint =>
      'Print the waiver, have the athlete sign it, and mark it as delivered when received.';

  @override
  String get liberatoriaPaperDelivered => 'Paper waiver delivered.';

  @override
  String get liberatoriaPrint => 'Print';

  @override
  String get liberatoriaMarkDelivered => 'Mark as delivered';

  @override
  String get liberatoriaUndoDelivered => 'Undo delivery';

  @override
  String get liberatoriaSignTitle => 'Waiver';

  @override
  String get liberatoriaSignHere => 'Sign below';

  @override
  String get liberatoriaClearSignature => 'Clear signature';

  @override
  String get liberatoriaConfirmSign => 'Confirm and save';

  @override
  String get liberatoriaTutoreLabel => 'Parent/guardian\'s full name';

  @override
  String get liberatoriaTutoreRequired =>
      'Minor athlete: enter the parent/guardian\'s name';

  @override
  String get liberatoriaSignatureRequired => 'Signature is required';

  @override
  String get liberatoriaSignerAthlete => 'Athlete\'s signature';

  @override
  String get liberatoriaSignerTutore => 'Parent/guardian\'s signature';

  @override
  String get liberatoriaSigned => 'Waiver signed and archived';

  @override
  String get liberatoriaError => 'Waiver error';

  @override
  String get liberatoriaBirthDateMissing =>
      'Date of birth missing: complete the registration before signing the waiver';

  @override
  String get liberatoriaStats => 'Waivers';

  @override
  String boulderMessageCustom40(String max) {
    return 'Maximum number of boulders reached ($max)';
  }

  @override
  String boulderMessageCustom41(
    String max,
    String esistenti,
    String disponibili,
  ) {
    return 'The limit of $max boulders has been exceeded: $esistenti already exist, you can create $disponibili more.';
  }

  @override
  String get adminAlertMessageCustom1 => 'Athlete alerts from the app';

  @override
  String get adminAlertMessageCustom2 => 'No new alerts';

  @override
  String adminAlertMessageCustom24(Object socio) {
    return '$socio made a change from the app.';
  }

  @override
  String get adminAlertMessageCustom26 => 'Alert';

  @override
  String get adminAlertMessageCustom3 => 'Mark all as read';

  @override
  String adminAlertMessageCustom4(Object error) {
    return 'Error loading alerts: $error';
  }

  @override
  String adminAlertMessageCustom5(Object error) {
    return 'Unable to open the page: $error';
  }

  @override
  String get administrationMessaggeCustom85 => 'Admin menu (smartphone)';

  @override
  String get administrationMessaggeCustom86 =>
      'On the smartphone home the item goes in the side menu instead of the grid. Assign it only to non-member roles.';

  @override
  String get appLockBiometricReason => 'Unlock the app';

  @override
  String get appLockLogout => 'Sign out';

  @override
  String appLockMessage(int minutes) {
    return 'For your security the app was locked after $minutes minutes of inactivity.';
  }

  @override
  String get appLockOrPassword => 'or enter your password';

  @override
  String get appLockPasswordLabel => 'Password';

  @override
  String get appLockTitle => 'App locked';

  @override
  String get appLockUnlock => 'Unlock';

  @override
  String get appLockUnlockBiometric => 'Unlock with biometrics';

  @override
  String appLockWarning(int seconds) {
    return 'No activity: the app will lock in $seconds seconds';
  }

  @override
  String get appLockWrongPassword => 'Wrong password';

  @override
  String get biometricEnableFailed =>
      'Verification failed: biometric unlock was not enabled';

  @override
  String get biometricEnableReason => 'Confirm to enable biometric unlock';

  @override
  String get biometricEnabledMessage => 'Biometric unlock enabled';

  @override
  String get biometricOfferEnable => 'Enable';

  @override
  String get biometricOfferLater => 'Not now';

  @override
  String biometricOfferMessage(int minutes) {
    return 'After $minutes minutes of inactivity the app locks. Do you want to unlock it with your face or fingerprint (Face ID, Touch ID, Windows Hello) instead of typing your password?\n\nYou can change this at any time from the Account page.';
  }

  @override
  String get biometricOfferTitle => 'Faster unlock';

  @override
  String get biometricSettingSubtitle =>
      'Face ID, Touch ID, Windows Hello or fingerprint';

  @override
  String get biometricSettingTitle => 'Biometric unlock';

  @override
  String get commonClearSearch => 'Clear search';

  @override
  String get deleteAccountMessageCustom1 => 'Delete account';

  @override
  String get deleteAccountMessageCustom10 =>
      'Your request is sent to the organisers, who delete the account within 30 days. After sending it you will be signed out of the app.';

  @override
  String get deleteAccountMessageCustom11 => 'Reason (optional)';

  @override
  String get deleteAccountMessageCustom12 => 'Password';

  @override
  String get deleteAccountMessageCustom13 => 'Enter your password to confirm';

  @override
  String get deleteAccountMessageCustom14 => 'Send deletion request';

  @override
  String get deleteAccountMessageCustom15 => 'Incorrect password';

  @override
  String get deleteAccountMessageCustom16 => 'Enter your password';

  @override
  String deleteAccountMessageCustom17(Object error) {
    return 'Unable to send the request: $error';
  }

  @override
  String get deleteAccountMessageCustom18 => 'Request sent';

  @override
  String get deleteAccountMessageCustom19 =>
      'Your deletion request has been sent to the organizers. Your account will be deleted within 30 days. You will now be signed out.';

  @override
  String get deleteAccountMessageCustom2 =>
      'You can ask for your account and personal data to be deleted, as provided by Art. 17 of EU Regulation 2016/679 (GDPR, right to erasure).';

  @override
  String get deleteAccountMessageCustom21 => 'Deletion requests';

  @override
  String get deleteAccountMessageCustom22 =>
      'Athletes\' requests to delete their account and data.';

  @override
  String get deleteAccountMessageCustom23 => 'Open';

  @override
  String get deleteAccountMessageCustom24 => 'Completed';

  @override
  String get deleteAccountMessageCustom25 => 'All';

  @override
  String get deleteAccountMessageCustom26 => 'No requests';

  @override
  String deleteAccountMessageCustom27(Object date) {
    return 'Requested on $date';
  }

  @override
  String deleteAccountMessageCustom28(Object date) {
    return 'Completed on $date';
  }

  @override
  String deleteAccountMessageCustom29(Object reason) {
    return 'Reason: $reason';
  }

  @override
  String get deleteAccountMessageCustom3 => 'What will be deleted';

  @override
  String get deleteAccountMessageCustom30 => 'Delete user';

  @override
  String get deleteAccountMessageCustom31 => 'Users';

  @override
  String get deleteAccountMessageCustom32 => 'Mark as completed';

  @override
  String get deleteAccountMessageCustom33 =>
      'Mark this request as completed? Do it after deleting the user and the athlete\'s data: the request will disappear from the bell.';

  @override
  String get deleteAccountMessageCustom34 => 'Note (optional)';

  @override
  String get deleteAccountMessageCustom36 => 'Request marked as completed';

  @override
  String deleteAccountMessageCustom37(Object error) {
    return 'Error: $error';
  }

  @override
  String get deleteAccountMessageCustom38 => 'Account deletion request';

  @override
  String deleteAccountMessageCustom39(Object socio) {
    return '$socio asked to delete their account';
  }

  @override
  String get deleteAccountMessageCustom4 =>
      'Your app account and email/password sign-in';

  @override
  String get deleteAccountMessageCustom40 => 'User already deleted';

  @override
  String get deleteAccountMessageCustom5 =>
      'Your personal and contact details and profile photo';

  @override
  String get deleteAccountMessageCustom6 =>
      'Competition registrations, boulder results and signed release forms';

  @override
  String get deleteAccountMessageCustom7 => 'What we keep';

  @override
  String get deleteAccountMessageCustom8 =>
      'Rankings already published for past competitions may be kept in anonymous form.';

  @override
  String get deleteAccountMessageCustom9 => 'How it works';

  @override
  String get deleteAllDataMessageCustom1 => 'Delete all data';

  @override
  String get deleteAllDataMessageCustom2 =>
      'Also delete all the athlete\'s data: competition registrations, results, signed release forms and photo.';

  @override
  String get deleteAllDataMessageCustom3 => 'Delete all data?';

  @override
  String get deleteAllDataMessageCustom4 =>
      'The user and all the athlete\'s data, including registrations, results, release forms and photo, will be permanently deleted. This cannot be undone.';

  @override
  String deleteAllDataMessageCustom5(Object files) {
    return 'User and data deleted ($files files removed)';
  }

  @override
  String deleteAllDataMessageCustom6(Object errors) {
    return 'User and data deleted, but some files were not removed: $errors';
  }

  @override
  String get emailMessageCustom65 => 'Variable';

  @override
  String get emailMessageCustom66 => 'Select a variable from the catalogue';

  @override
  String get emailMessageCustom67 =>
      'All catalogue variables are already in the template';

  @override
  String get emailMessageCustom68 =>
      'Variable not in the catalogue: it is not filled in automatically';

  @override
  String emailMessageCustom69(String error) {
    return 'Error loading the variable catalogue: $error';
  }

  @override
  String get emailMessageCustom70 =>
      'The value is provided by the feature that sends the email';

  @override
  String get emailMessageCustom71 => 'Insert button';

  @override
  String get emailMessageCustom72 => 'New button';

  @override
  String get emailMessageCustom73 => 'Edit button';

  @override
  String get emailMessageCustom74 => 'Button text';

  @override
  String get emailMessageCustom75 => 'Link opened on click';

  @override
  String get emailMessageCustom76 =>
      'Enter a full address starting with https://';

  @override
  String get emailMessageCustom77 => 'Colour';

  @override
  String get emailMessageCustom78 => 'Delete button';

  @override
  String emailMessageCustom79(String links) {
    return 'Links not allowed: use https:// addresses (or mailto: for emails). To fix: $links';
  }

  @override
  String get emailMessageCustom80 => 'Required field';

  @override
  String get emailMessageCustom81 => 'Duplicate from';

  @override
  String get emailMessageCustom82 => 'Template to duplicate';

  @override
  String get emailMessageCustom83 => 'Select an active template';

  @override
  String get emailMessageCustom84 => 'No active templates available';

  @override
  String get emailMessageCustom85 => 'Search';

  @override
  String get emailMessageCustom86 => 'Delete';

  @override
  String get emailMessageCustom87 => 'Delete draft';

  @override
  String emailMessageCustom88(String code, String language, String version) {
    return 'Permanently delete the draft $code · $language · v$version? This cannot be undone.';
  }

  @override
  String get emailMessageCustom89 => 'Yes, delete';

  @override
  String get emailMessageCustom90 => 'Draft deleted.';

  @override
  String get emailMessageCustom91 =>
      'Only drafts that have never been published can be deleted';

  @override
  String get emailMessageCustom92 =>
      'This template has other versions: it cannot be deleted';

  @override
  String emailMessageCustom93(String references) {
    return 'Template in use, it cannot be deleted: $references';
  }

  @override
  String get helpGuideOpenError => 'Unable to open the guide';

  @override
  String get helpGuideTooltip => 'Guide';

  @override
  String get memberAccountMessageCustom1 => 'Account';

  @override
  String get memberAccountMessageCustom2 => 'Change password';

  @override
  String get memberAccountMessageCustom3 => 'Privacy policy';

  @override
  String get memberAccountMessageCustom4 => 'About';

  @override
  String memberAccountMessageCustom5(Object version) {
    return 'Version $version';
  }

  @override
  String get memberAccountMessageCustom6 => 'Developers';

  @override
  String get memberAccountMessageCustom7 => 'Support';

  @override
  String get memberAdmNotifMessageCustom10 =>
      'Notification text in English (optional)';

  @override
  String get memberAdmNotifMessageCustom11 =>
      'If the English text is empty, devices in English will receive the Italian text.';

  @override
  String get memberAdmNotifMessageCustom13 => 'Send notification';

  @override
  String memberAdmNotifMessageCustom15(Object sent) {
    return 'Notification sent to $sent devices';
  }

  @override
  String get memberAdmNotifMessageCustom9 => 'Notification text in Italian';

  @override
  String get memberAppUpdateAction => 'Update';

  @override
  String get memberAppUpdateAvailable =>
      'A new version of the app is available';

  @override
  String get memberForgotPasswordButton => 'Forgot password?';

  @override
  String get memberForgotPasswordConfirm => 'Send';

  @override
  String get memberForgotPasswordError =>
      'The request could not be completed, please try again later';

  @override
  String get memberForgotPasswordInvalidEmail => 'Enter a valid email address';

  @override
  String get memberForgotPasswordMessage =>
      'You will receive an email with a temporary password';

  @override
  String get memberForgotPasswordSent =>
      'If the address is registered you will shortly receive an email with a temporary password: you will be asked to change it at the first sign in.';

  @override
  String get memberForgotPasswordTitle => 'Forgot password';

  @override
  String get memberInstallBannerText =>
      'Install Boulder Competition on your phone: it opens like an app and you can receive competition notifications.';

  @override
  String get memberInstallButton => 'Install';

  @override
  String get memberInstallHowTo => 'How to';

  @override
  String get memberInstallIosOk => 'Got it';

  @override
  String get memberInstallIosStep1 =>
      'Tap the browser\'s Share button (the square with the arrow pointing up).';

  @override
  String get memberInstallIosStep2 =>
      'Scroll down, choose \"Add to Home Screen\", then confirm with \"Add\".';

  @override
  String get memberInstallIosStep3 =>
      'Open Boulder Competition from the Home Screen icon and sign in: from there you can enable notifications.';

  @override
  String get memberInstallIosTitle => 'Add to Home Screen';

  @override
  String get memberInstallLater => 'Not now';

  @override
  String get memberMessageCustom10 => 'Good afternoon';

  @override
  String get memberMessageCustom11 => 'Good evening';

  @override
  String get memberMessageCustom3 => 'Log out';

  @override
  String get memberMessageCustom4 =>
      'No menu items are available for your profile. Contact the organisers.';

  @override
  String memberMessageCustom49(Object error) {
    return 'Push notifications are unavailable: $error';
  }

  @override
  String get memberMessageCustom50 => 'Change profile photo';

  @override
  String get memberMessageCustom51 => 'Choose from gallery';

  @override
  String get memberMessageCustom52 => 'Take a photo';

  @override
  String get memberMessageCustom53 => 'Upload a JPEG file';

  @override
  String get memberMessageCustom54 => 'Profile photo updated';

  @override
  String memberMessageCustom55(Object error) {
    return 'Error updating profile photo: $error';
  }

  @override
  String get memberMessageCustom56 => 'Invalid or unsupported image format';

  @override
  String get memberMessageCustom57 => 'Administration';

  @override
  String get memberMessageCustom9 => 'Good morning';

  @override
  String get memberPhotoCheckMessageCustom1 => 'Photo to be checked';

  @override
  String get memberPhotoCheckMessageCustom2 =>
      'The photo will be uploaded, but it may not be suitable as a profile photo:';

  @override
  String get memberPhotoCheckMessageCustom3 => 'no face was detected';

  @override
  String get memberPhotoCheckMessageCustom4 =>
      'there is more than one person in the photo';

  @override
  String get memberPhotoCheckMessageCustom5 =>
      'the face is too small: move closer or crop the photo';

  @override
  String get memberPhotoCheckMessageCustom6 =>
      'the face is not looking straight at the camera';

  @override
  String get memberPhotoCheckMessageCustom7 => 'the eyes seem to be closed';

  @override
  String get memberPhotoCheckMessageCustom8 =>
      'You can replace it at any time from the Account menu.';

  @override
  String get memberPushWebEnableAction => 'Enable';

  @override
  String get memberPushWebEnablePrompt =>
      'Do you want to receive club notifications in this browser?';

  @override
  String get menuFilterMessageCustom1 => 'All';

  @override
  String get menuFilterMessageCustom2 => 'Desktop';

  @override
  String get menuFilterMessageCustom3 => 'Mobile';

  @override
  String get menuFilterMessageCustom4 => 'Mobile Admin';

  @override
  String get menuFilterMessageCustom5 => 'No items for this filter';

  @override
  String get notifSendMessageCustom1 => 'Athlete notifications';

  @override
  String get notifSendMessageCustom2 =>
      'The notification title will be the club name. Only the selected athletes who installed the app and enabled notifications will receive it.';

  @override
  String notifSendMessageCustom3(Object min) {
    return 'Write at least $min characters';
  }

  @override
  String get notifSendMessageCustom4 => 'Select at least one athlete';

  @override
  String notifSendMessageCustom5(Object count) {
    return 'The notification will be sent to $count selected athletes.';
  }

  @override
  String notifSendMessageCustom6(Object count) {
    return '$count of them don\'t have the app or haven\'t enabled notifications and won\'t receive it:';
  }

  @override
  String get notifSendMessageCustom7 =>
      'None of the selected athletes has the app with notifications enabled: the notification cannot be delivered.';

  @override
  String get notifSendMessageCustom8 => 'No athletes';

  @override
  String notifSendMessageCustom9(Object sent, Object count) {
    return 'Notification sent to $sent devices. $count athletes without the app did not receive it.';
  }

  @override
  String get notificheMessageCustom1 => 'Notifications';

  @override
  String get notificheMessageCustom10 => 'Code';

  @override
  String get notificheMessageCustom11 => 'E.g. NEW_EVENT';

  @override
  String get notificheMessageCustom12 => 'The code cannot contain spaces';

  @override
  String get notificheMessageCustom13 => 'Notification text';

  @override
  String get notificheMessageCustom14 => 'Notification updated';

  @override
  String get notificheMessageCustom15 => 'Notification created';

  @override
  String get notificheMessageCustom16 => 'Notification translations';

  @override
  String get notificheMessageCustom17 =>
      'No translations configured (the default text is used)';

  @override
  String notificheMessageCustom18(Object notifica) {
    return 'Default text (fallback): \"$notifica\"';
  }

  @override
  String get notificheMessageCustom19 => 'Translated text';

  @override
  String get notificheMessageCustom2 => 'Parameterized notification texts';

  @override
  String notificheMessageCustom20(Object notifica) {
    return 'If no translation is entered for this language, the default text will be used: \"$notifica\"';
  }

  @override
  String get notificheMessageCustom3 => 'No notifications configured';

  @override
  String get notificheMessageCustom4 => 'New Notification';

  @override
  String get notificheMessageCustom5 => 'Delete notification';

  @override
  String notificheMessageCustom6(Object codice) {
    return 'Do you want to delete \"$codice\"?\nIts translations will be deleted as well.';
  }

  @override
  String get notificheMessageCustom7 => 'Notification deleted';

  @override
  String get notificheMessageCustom8 => 'Edit Notification';

  @override
  String get notificheMessageCustom9 => 'Notification text configuration';

  @override
  String get parametriDocMessageCustom1 => 'New document';

  @override
  String get parametriDocMessageCustom10 => 'Actions';

  @override
  String get parametriDocMessageCustom11 => 'Edit';

  @override
  String get parametriDocMessageCustom12 => 'Delete configuration';

  @override
  String parametriDocMessageCustom13(String template, String funzione) {
    return 'Remove document $template from feature $funzione?';
  }

  @override
  String parametriDocMessageCustom14(String error) {
    return 'Error loading configured documents: $error';
  }

  @override
  String parametriDocMessageCustom15(String error) {
    return 'Error while deleting: $error';
  }

  @override
  String get parametriDocMessageCustom16 => 'New feature document';

  @override
  String get parametriDocMessageCustom17 => 'Edit feature document';

  @override
  String get parametriDocMessageCustom18 => 'Save';

  @override
  String get parametriDocMessageCustom19 => 'Saving...';

  @override
  String get parametriDocMessageCustom2 => 'No documents configured';

  @override
  String get parametriDocMessageCustom20 => 'Required field';

  @override
  String get parametriDocMessageCustom21 =>
      'Dart page or Supabase function name (e.g. registration_form.new)';

  @override
  String get parametriDocMessageCustom22 =>
      'Invalid format: use lowercase letters, digits, \'_\', \'.\' or \'-\'';

  @override
  String get parametriDocMessageCustom23 => 'Select the template';

  @override
  String get parametriDocMessageCustom24 =>
      'No active template with a published version';

  @override
  String get parametriDocMessageCustom25 =>
      'Generate the PDF from the published template';

  @override
  String get parametriDocMessageCustom26 =>
      'Attach the PDF to the email sent by the feature';

  @override
  String get parametriDocMessageCustom27 =>
      'Upload the PDF to the feature\'s document archive';

  @override
  String get parametriDocMessageCustom28 => 'Notes';

  @override
  String get parametriDocMessageCustom29 => 'Configuration saved';

  @override
  String get parametriDocMessageCustom3 => 'Feature';

  @override
  String parametriDocMessageCustom30(String error) {
    return 'Error while saving: $error';
  }

  @override
  String get parametriDocMessageCustom31 =>
      'This template is already configured for this feature';

  @override
  String get parametriDocMessageCustom32 => 'Configuration not found';

  @override
  String get parametriDocMessageCustom38 => 'Enter a non-negative whole number';

  @override
  String get parametriDocMessageCustom39 =>
      'When disabled the document is not produced';

  @override
  String get parametriDocMessageCustom4 => 'Document template';

  @override
  String parametriDocMessageCustom40(String error) {
    return 'Error loading templates: $error';
  }

  @override
  String get parametriDocMessageCustom43 =>
      'This feature does not upload documents to the archive';

  @override
  String get parametriDocMessageCustom44 => 'New user (security)';

  @override
  String get parametriDocMessageCustom49 => 'Forgot password (athlete app)';

  @override
  String get parametriDocMessageCustom5 => 'Create';

  @override
  String get parametriDocMessageCustom6 => 'Attach to email';

  @override
  String get parametriDocMessageCustom7 => 'Upload to archive';

  @override
  String get parametriDocMessageCustom8 => 'Order';

  @override
  String get parametriDocMessageCustom9 => 'Active';

  @override
  String get parametriMailMessageCustom1 => 'New email';

  @override
  String get parametriMailMessageCustom10 => 'Delete configuration';

  @override
  String parametriMailMessageCustom11(String template, String funzione) {
    return 'Remove email $template from feature $funzione?';
  }

  @override
  String parametriMailMessageCustom12(String error) {
    return 'Error loading configured emails: $error';
  }

  @override
  String parametriMailMessageCustom13(String error) {
    return 'Error while deleting: $error';
  }

  @override
  String get parametriMailMessageCustom14 => 'New feature email';

  @override
  String get parametriMailMessageCustom15 => 'Edit feature email';

  @override
  String get parametriMailMessageCustom16 => 'Save';

  @override
  String get parametriMailMessageCustom17 => 'Saving...';

  @override
  String get parametriMailMessageCustom18 => 'Required field';

  @override
  String get parametriMailMessageCustom19 => 'Select the email template';

  @override
  String get parametriMailMessageCustom2 => 'No emails configured';

  @override
  String get parametriMailMessageCustom20 => 'No email template available';

  @override
  String get parametriMailMessageCustom21 =>
      'The email is sent automatically by the feature, attaching the documents configured with \"Attach to email\"';

  @override
  String get parametriMailMessageCustom22 =>
      'When disabled the email is ignored';

  @override
  String get parametriMailMessageCustom23 => 'Notes';

  @override
  String get parametriMailMessageCustom24 => 'Configuration saved';

  @override
  String parametriMailMessageCustom25(String error) {
    return 'Error while saving: $error';
  }

  @override
  String get parametriMailMessageCustom26 =>
      'This email template is already configured for this feature';

  @override
  String get parametriMailMessageCustom27 => 'Configuration not found';

  @override
  String get parametriMailMessageCustom28 =>
      'Enter a non-negative whole number';

  @override
  String parametriMailMessageCustom29(String error) {
    return 'Error loading email templates: $error';
  }

  @override
  String get parametriMailMessageCustom3 => 'Feature';

  @override
  String get parametriMailMessageCustom32 => 'not active';

  @override
  String get parametriMailMessageCustom4 => 'Email template';

  @override
  String get parametriMailMessageCustom5 => 'Send email';

  @override
  String get parametriMailMessageCustom6 => 'Order';

  @override
  String get parametriMailMessageCustom7 => 'Active';

  @override
  String get parametriMailMessageCustom8 => 'Actions';

  @override
  String get parametriMailMessageCustom9 => 'Edit';

  @override
  String get parametriMessageCustom1 => 'Team parameters';

  @override
  String get parametriMessageCustom10 => 'Required field';

  @override
  String get parametriMessageCustom12 => 'Parameters saved successfully';

  @override
  String get parametriMessageCustom13 => 'Error while saving parameters';

  @override
  String get parametriMessageCustom14 => 'Error while loading parameters';

  @override
  String get parametriMessageCustom15 => 'Team parameters not found';

  @override
  String get parametriMessageCustom19 => 'General';

  @override
  String get parametriMessageCustom2 => 'Name';

  @override
  String get parametriMessageCustom20 => 'Documents';

  @override
  String get parametriMessageCustom21 => 'Mail';

  @override
  String get parametriMessageCustom23 => 'Email sender';

  @override
  String get parametriMessageCustom25 => 'Team logo';

  @override
  String get parametriMessageCustom26 => 'Upload image';

  @override
  String get parametriMessageCustom27 =>
      'Invalid format: use JPEG, GIF, PNG or WEBP';

  @override
  String parametriMessageCustom28(String mb) {
    return 'Image too large (maximum $mb MB)';
  }

  @override
  String parametriMessageCustom29(String error) {
    return 'Error loading the logo: $error';
  }

  @override
  String get parametriMessageCustom30 => 'No logo uploaded';

  @override
  String get parametriMessageCustom31 => 'Default theme';

  @override
  String get parametriMessageCustom32 =>
      'Applies to all users; everyone can change it from the Theme menu';

  @override
  String get parametriMessageCustom33 => 'Remove logo';

  @override
  String get parametriMessageCustom34 => 'Notifications enabled';

  @override
  String get parametriMessageCustom35 => 'Activation notification code';

  @override
  String get parametriMessageCustom36 => 'Deactivation notification code';

  @override
  String get parametriMessageCustom37 => 'Send notification';

  @override
  String get parametriMessageCustom39 => 'Don\'t send';

  @override
  String get parametriMessageCustom40 => 'Send notification';

  @override
  String parametriMessageCustom41(Object codice, Object sent) {
    return 'Notification \"$codice\" sent to $sent devices';
  }

  @override
  String parametriMessageCustom42(Object error) {
    return 'Error while sending the notification: $error';
  }

  @override
  String parametriMessageCustom43(Object error) {
    return 'Unable to count the athletes: $error';
  }

  @override
  String get parametriMessageCustom9 => 'Save';

  @override
  String get passwordVisibilityHide => 'Hide password';

  @override
  String get passwordVisibilityShow => 'Show password';

  @override
  String get pdfMessageCustom1 => 'Generate PDF';

  @override
  String get pdfMessageCustom10 => 'No data';

  @override
  String get pdfMessageCustom11 =>
      'Data not available yet, please try again shortly';

  @override
  String get pdfMessageCustom2 => 'Download PDF';

  @override
  String get pdfMessageCustom3 => 'Save the PDF';

  @override
  String get pdfMessageCustom4 => 'PDF saved';

  @override
  String pdfMessageCustom5(Object error) {
    return 'Unable to save the PDF: $error';
  }

  @override
  String pdfMessageCustom6(Object error) {
    return 'Unable to create the PDF: $error';
  }

  @override
  String pdfMessageCustom7(Object page, Object pages) {
    return 'Page $page of $pages';
  }

  @override
  String pdfMessageCustom8(Object date) {
    return 'Generated on $date';
  }

  @override
  String pdfMessageCustom9(Object filter) {
    return 'Filter: $filter';
  }

  @override
  String get photoCropMessageCustom1 => 'Center your face';

  @override
  String get photoCropMessageCustom2 =>
      'Move and resize the circle so that it contains your face: this is the part of the photo shown in the app. The full photo is kept.';

  @override
  String get photoCropMessageCustom3 => 'Confirm';

  @override
  String get privacyPdfMessageCustom1 => 'Privacy policy (PDF)';

  @override
  String get privacyPdfMessageCustom10 => 'Privacy policy removed';

  @override
  String privacyPdfMessageCustom11(Object error) {
    return 'Error: $error';
  }

  @override
  String get privacyPdfMessageCustom12 =>
      'Remove the privacy policy? The athletes\' app will go back to showing the generic one.';

  @override
  String get privacyPdfMessageCustom13 =>
      'The PDF is saved immediately, without pressing Save.';

  @override
  String get privacyPdfMessageCustom2 =>
      'No PDF uploaded: the athletes\' app opens the generic policy.';

  @override
  String get privacyPdfMessageCustom3 =>
      'PDF uploaded: the athletes\' app opens this document.';

  @override
  String get privacyPdfMessageCustom4 => 'Upload PDF';

  @override
  String get privacyPdfMessageCustom5 => 'Open';

  @override
  String get privacyPdfMessageCustom6 => 'Remove PDF';

  @override
  String get privacyPdfMessageCustom7 => 'Invalid file: choose a PDF document.';

  @override
  String privacyPdfMessageCustom8(Object max) {
    return 'The PDF exceeds the maximum size of $max MB.';
  }

  @override
  String get privacyPdfMessageCustom9 => 'Privacy policy uploaded';

  @override
  String get profilePhotoMessageCustom1 => 'Download photo';

  @override
  String get profilePhotoMessageCustom2 => 'Photo saved';

  @override
  String profilePhotoMessageCustom3(Object error) {
    return 'Error saving the photo: $error';
  }

  @override
  String get profilePhotoMessageCustom4 => 'Save the photo';

  @override
  String get pushLinkMessageCustom1 => 'Open';

  @override
  String get registrationBatchMessageCustom23 => 'Retry';

  @override
  String get registrationBatchMessageCustom3 =>
      'Search by surname or first name';

  @override
  String registrationBatchMessageCustom5(String selected, String total) {
    return 'Selected: $selected of $total';
  }

  @override
  String get securityLogMessageCustom1 => 'Log / trace';

  @override
  String get securityLogMessageCustom10 => 'All';

  @override
  String get securityLogMessageCustom11 => 'Insert';

  @override
  String get securityLogMessageCustom12 => 'Update';

  @override
  String get securityLogMessageCustom13 => 'Delete';

  @override
  String get securityLogMessageCustom14 => 'Search by description';

  @override
  String get securityLogMessageCustom15 => 'Reset filters';

  @override
  String get securityLogMessageCustom16 => 'No operations found';

  @override
  String securityLogMessageCustom17(String error) {
    return 'Loading error: $error';
  }

  @override
  String get securityLogMessageCustom18 => 'Load more';

  @override
  String get securityLogMessageCustom19 => 'Date/time';

  @override
  String get securityLogMessageCustom2 =>
      'Database operations: who, what and when';

  @override
  String get securityLogMessageCustom20 => 'Reference';

  @override
  String get securityLogMessageCustom21 => 'Changed fields';

  @override
  String get securityLogMessageCustom22 => 'Details';

  @override
  String get securityLogMessageCustom23 => 'Field';

  @override
  String get securityLogMessageCustom24 => 'Before';

  @override
  String get securityLogMessageCustom25 => 'After';

  @override
  String get securityLogMessageCustom26 => 'Value';

  @override
  String get securityLogMessageCustom27 => 'Roles';

  @override
  String get securityLogMessageCustom28 => 'Source';

  @override
  String get securityLogMessageCustom29 => 'IP address';

  @override
  String get securityLogMessageCustom3 => 'From';

  @override
  String get securityLogMessageCustom30 => 'Device';

  @override
  String get securityLogMessageCustom31 => 'Transaction';

  @override
  String get securityLogMessageCustom32 => 'Record';

  @override
  String get securityLogMessageCustom33 => 'Same transaction';

  @override
  String securityLogMessageCustom34(String tx) {
    return 'Transaction $tx';
  }

  @override
  String get securityLogMessageCustom35 => 'Close';

  @override
  String get securityLogMessageCustom36 => 'App';

  @override
  String get securityLogMessageCustom37 => 'Service';

  @override
  String get securityLogMessageCustom38 => 'Anonymous';

  @override
  String get securityLogMessageCustom39 => 'SQL / Dashboard';

  @override
  String get securityLogMessageCustom4 => 'To';

  @override
  String get securityLogMessageCustom40 =>
      'The start date cannot be after the end date';

  @override
  String securityLogMessageCustom41(int count) {
    return '$count operations';
  }

  @override
  String get securityLogMessageCustom42 => 'System';

  @override
  String get securityLogMessageCustom43 => 'Search by surname and name';

  @override
  String get securityLogMessageCustom44 => 'Operation';

  @override
  String get securityLogMessageCustom45 => 'Who changed what and when';

  @override
  String get securityLogMessageCustom46 => 'Export to Excel';

  @override
  String get securityLogMessageCustom47 => 'Operations';

  @override
  String get securityLogMessageCustom48 => 'Field details';

  @override
  String get securityLogMessageCustom49 => 'Filters';

  @override
  String get securityLogMessageCustom5 => 'User';

  @override
  String get securityLogMessageCustom50 => 'Filter';

  @override
  String get securityLogMessageCustom52 => 'Database role';

  @override
  String get securityLogMessageCustom54 => 'Log ID';

  @override
  String get securityLogMessageCustom55 => 'Period';

  @override
  String get securityLogMessageCustom56 => 'Exported rows';

  @override
  String get securityLogMessageCustom57 => 'Exported on';

  @override
  String get securityLogMessageCustom58 => 'Save the Excel file';

  @override
  String securityLogMessageCustom59(int count) {
    return '$count operations exported';
  }

  @override
  String get securityLogMessageCustom6 => 'Athlete';

  @override
  String securityLogMessageCustom60(String error) {
    return 'Export failed: $error';
  }

  @override
  String securityLogMessageCustom61(String max) {
    return 'Over the limit of $max rows: the most recent ones were exported. Narrow the filters to export everything.';
  }

  @override
  String get securityLogMessageCustom7 => 'Competition';

  @override
  String get securityLogMessageCustom8 => 'Table';

  @override
  String get securityLogMessageCustom9 => 'All tables';

  @override
  String get securityMessageCustom1 => 'Template Doc';

  @override
  String get securityMessageCustom2 =>
      'Manage release form and other document templates.';

  @override
  String get sociMessageCustom184 => 'Select all';

  @override
  String get sociMessageCustom185 => 'Deselect all';

  @override
  String get sociMessageCustom21 => 'Error loading athletes';

  @override
  String get templateDocMessageCustom1 => 'Document templates';

  @override
  String get templateDocMessageCustom10 => 'Waiver';

  @override
  String get templateDocMessageCustom11 => 'Privacy';

  @override
  String get templateDocMessageCustom12 => 'Other';

  @override
  String get templateDocMessageCustom13 => 'Version';

  @override
  String get templateDocMessageCustom15 => 'Draft';

  @override
  String get templateDocMessageCustom16 => 'Published';

  @override
  String get templateDocMessageCustom17 => 'Archived';

  @override
  String get templateDocMessageCustom18 => 'Active';

  @override
  String get templateDocMessageCustom19 => 'No templates found';

  @override
  String get templateDocMessageCustom2 => 'Release forms and other documents';

  @override
  String get templateDocMessageCustom20 =>
      'You don\'t have permission to manage document templates';

  @override
  String templateDocMessageCustom21(String codice) {
    return 'Delete template $codice and all its versions?';
  }

  @override
  String get templateDocMessageCustom22 => 'Template deleted';

  @override
  String get templateDocMessageCustom23 => 'Required field';

  @override
  String get templateDocMessageCustom24 =>
      'Use only uppercase letters, digits and underscores (e.g. MEMBER_WAIVER)';

  @override
  String get templateDocMessageCustom25 =>
      'A template with this code already exists';

  @override
  String get templateDocMessageCustom26 => 'The document text is required';

  @override
  String get templateDocMessageCustom27 => 'Unrecognized variables:';

  @override
  String get templateDocMessageCustom28 => 'Logos';

  @override
  String get templateDocMessageCustom29 => 'Add logo';

  @override
  String get templateDocMessageCustom3 => 'New template';

  @override
  String templateDocMessageCustom30(int max) {
    return 'Maximum $max logos';
  }

  @override
  String get templateDocMessageCustom31 => 'The logo exceeds 1 MB';

  @override
  String get templateDocMessageCustom32 => 'Invalid format: use PNG or JPG';

  @override
  String get templateDocMessageCustom33 => 'Document text';

  @override
  String get templateDocMessageCustom34 => 'Import from .txt';

  @override
  String get templateDocMessageCustom35 => 'PDF preview';

  @override
  String get templateDocMessageCustom36 => 'Save draft';

  @override
  String get templateDocMessageCustom37 => 'Save and publish';

  @override
  String get templateDocMessageCustom38 => 'Draft saved';

  @override
  String get templateDocMessageCustom39 => 'Template published';

  @override
  String get templateDocMessageCustom4 => 'Edit template';

  @override
  String get templateDocMessageCustom40 => 'Version history';

  @override
  String get templateDocMessageCustom41 => 'Load in editor';

  @override
  String templateDocMessageCustom42(int versione) {
    return 'Version $versione loaded in the editor: saving will create a new version';
  }

  @override
  String get templateDocMessageCustom43 => 'Heading';

  @override
  String get templateDocMessageCustom44 => 'Subheading';

  @override
  String get templateDocMessageCustom45 => 'Bold';

  @override
  String get templateDocMessageCustom46 => 'Bulleted list';

  @override
  String get templateDocMessageCustom47 =>
      'Available variables (tap to insert)';

  @override
  String get templateDocMessageCustom48 => 'Move left';

  @override
  String get templateDocMessageCustom49 => 'Move right';

  @override
  String get templateDocMessageCustom5 => 'Search by code or description';

  @override
  String get templateDocMessageCustom50 => 'Remove logo';

  @override
  String get templateDocMessageCustom51 => 'Delete';

  @override
  String get templateDocMessageCustom52 => 'Edit';

  @override
  String get templateDocMessageCustom53 =>
      'Formatting: # Heading, ## Subheading, **bold**, ++underline++, color (text color button), - list. Variables: <<variable>> (free width) or <<variable:30>> (fixed width of 30 characters, longer values are truncated). New page: [pagina] alone on a line.';

  @override
  String get templateDocMessageCustom54 => 'Error';

  @override
  String get templateDocMessageCustom55 => 'Published version';

  @override
  String get templateDocMessageCustom56 => 'None';

  @override
  String get templateDocMessageCustom57 => 'Close';

  @override
  String get templateDocMessageCustom58 => 'Cancel';

  @override
  String get templateDocMessageCustom6 => 'All types';

  @override
  String get templateDocMessageCustom60 => 'Duplicate';

  @override
  String get templateDocMessageCustom61 => 'Duplicate template';

  @override
  String get templateDocMessageCustom62 => 'Template to copy';

  @override
  String get templateDocMessageCustom63 => 'Create as draft';

  @override
  String get templateDocMessageCustom64 => 'Template duplicated as draft';

  @override
  String get templateDocMessageCustom65 => 'No active templates';

  @override
  String get templateDocMessageCustom7 => 'Code';

  @override
  String get templateDocMessageCustom8 => 'Description';

  @override
  String get templateDocMessageCustom9 => 'Type';

  @override
  String get testEnvironmentMessage1 => 'Test environment';

  @override
  String get themeMessageCustom1 => 'Theme';

  @override
  String themeMessageCustom2(String tema) {
    return 'Team default ($tema)';
  }

  @override
  String get themeMessageCustom3 => 'Light';

  @override
  String get themeMessageCustom4 => 'Dark';

  @override
  String get themeMessageCustom5 => 'System';

  @override
  String get shellNavDashboard => 'Dashboard';

  @override
  String get shellNavCompetitions => 'Competitions';

  @override
  String get shellNavRankings => 'Rankings';

  @override
  String get shellNavCheckin => 'Check-in';

  @override
  String get adminAlertBoulderRegistrationTitle =>
      'New competition registration';

  @override
  String get adminAlertBoulderRegistrationDeletedTitle =>
      'Competition registration cancelled';

  @override
  String get adminAlertBoulderNewAthleteTitle => 'New athlete registered';

  @override
  String adminAlertBoulderRegistrationBody(
    String athlete,
    String race,
    String date,
    String category,
  ) {
    return '$athlete registered from the app for $race on $date (category: $category).';
  }

  @override
  String adminAlertBoulderRegistrationDeletedBody(
    String athlete,
    String race,
    String date,
  ) {
    return '$athlete cancelled from the app the registration for $race on $date.';
  }

  @override
  String adminAlertBoulderNewAthleteBody(String athlete, String email) {
    return '$athlete signed up from the app (email: $email).';
  }

  @override
  String get liberatoriaTemplate => 'Release form template';

  @override
  String get liberatoriaTemplateHelper =>
      'Text and logos are managed in Administration › Document templates (type Release form): the published version is used.';

  @override
  String get liberatoriaTemplateNone =>
      'No published template of type Release form: create one in Administration › Document templates.';

  @override
  String get liberatoriaTemplateRequired => 'Choose the release form template';

  @override
  String get liberatoriaTemplateNotPublished =>
      'The selected template has no published version';

  @override
  String get liberatoriaManageTemplates => 'Manage templates';

  @override
  String get parametriDocBoulderAthleteRegistration =>
      'Athlete sign-up from the app';

  @override
  String get parametriDocBoulderCompetitionRegistration =>
      'Competition registration from the app';

  @override
  String get parametriDocBoulderRegistrationForm =>
      'New competition registration from the back office';

  @override
  String get parametriDocBoulderImportCsv => 'Registrations import from CSV';

  @override
  String get athleteHomePhotoReminder =>
      'Upload a profile photo: it helps the organisers recognise you';

  @override
  String get userExistsMessageCustom1 => 'User already added';

  @override
  String get devicesMessageCustom1 => 'Devices';

  @override
  String get devicesMessageCustom2 =>
      'Phones used by athletes to access the app';

  @override
  String get devicesMessageCustom3 => 'Phone';

  @override
  String get devicesMessageCustom4 => 'Last access';

  @override
  String get devicesMessageCustom5 => 'iPhone/iPad and Android';

  @override
  String get devicesMessageCustom6 => 'Browser only';

  @override
  String get devicesMessageCustom7 => 'No registered devices';

  @override
  String devicesMessageCustom8(Object error) {
    return 'Error loading devices: $error';
  }

  @override
  String get devicesMessageCustom9 => 'Total';
}
