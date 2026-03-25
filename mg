package model;

public class Attraction {
    public String name, category, description;

    public Attraction(String name, String category, String description) {
        this.name = name;
        this.category = category;
        this.description = description;
    }

    @Override
    public String toString() { return name; }
}

package gui;

import model.Attraction;
import auth.AuthManager;

import javax.swing.*;
import javax.swing.event.DocumentEvent;
import javax.swing.event.DocumentListener;
import java.awt.*;
import java.util.*;
import java.util.List;

public class SmartCityDashboard extends JFrame {
    private DefaultListModel<Attraction> listModel = new DefaultListModel<>();
    private JList<Attraction> attractionList;
    private JTextArea detailsArea;
    private JTextField searchField;
    private JLabel statusLabel; // New: For showing counts
    private List<Attraction> masterList = new ArrayList<>();

    public SmartCityDashboard() {
        setTitle("Smart City Information System");
        setSize(850, 600);
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setLayout(new BorderLayout(15, 15));

        loadAttractions();

        // --- 1. North Panel: Search Bar ---
        searchField = new JTextField(25);
        JPanel searchPanel = new JPanel(new FlowLayout(FlowLayout.LEFT, 20, 10));
        searchPanel.setBorder(BorderFactory.createTitledBorder("Quick Search"));
        searchPanel.add(new JLabel("Type Name/Category:"));
        searchPanel.add(searchField);
        add(searchPanel, BorderLayout.NORTH);

        // --- 2. West Panel: Attraction List ---
        attractionList = new JList<>(listModel);
        attractionList.setSelectionBackground(new Color(100, 150, 250));
        JScrollPane listScroll = new JScrollPane(attractionList);
        listScroll.setPreferredSize(new Dimension(220, 0));
        add(listScroll, BorderLayout.WEST);

        // --- 3. Center Panel: Details View ---
        detailsArea = new JTextArea("Welcome! Select a spot to see Smart City details.");
        detailsArea.setEditable(false);
        detailsArea.setFont(new Font("Monospaced", Font.BOLD, 14));
        detailsArea.setMargin(new Insets(15, 15, 15, 15));
        detailsArea.setBackground(new Color(245, 245, 245));
        add(new JScrollPane(detailsArea), BorderLayout.CENTER);

        // --- 4. South Panel: Smart Statistics (New Change) ---
        statusLabel = new JLabel();
        updateStatistics(); // Initial count
        JPanel statusPanel = new JPanel(new FlowLayout(FlowLayout.CENTER));
        statusPanel.setBorder(BorderFactory.createLineBorder(Color.LIGHT_GRAY));
        statusPanel.add(statusLabel);
        add(statusPanel, BorderLayout.SOUTH);

        // --- Events ---
        attractionList.addListSelectionListener(e -> {
            Attraction selected = attractionList.getSelectedValue();
            if (selected != null) {
                detailsArea.setText(">> SMART CITY NODE INFO <<\n" +
                        "----------------------------\n" +
                        "LOCATION: " + selected.name.toUpperCase() + "\n" +
                        "TYPE:     " + selected.category + "\n" +
                        "STATUS:   Active & Connected\n" +
                        "DETAILS:  " + selected.description);
            }
        });

        searchField.getDocument().addDocumentListener(new DocumentListener() {
            public void insertUpdate(DocumentEvent e) { performSearch(); }
            public void removeUpdate(DocumentEvent e) { performSearch(); }
            public void changedUpdate(DocumentEvent e) { performSearch(); }
        });

        setLocationRelativeTo(null);
        setVisible(true);
    }

    // Task: Linear Search & Update Stats
    private void performSearch() {
        String query = searchField.getText().toLowerCase();
        listModel.clear();
        for (Attraction a : masterList) {
            if (a.name.toLowerCase().contains(query) || a.category.toLowerCase().contains(query)) {
                listModel.addElement(a);
            }
        }
        updateStatistics(); // Update count based on filtered list
    }

    // New: Logical module to count specific categories
    private void updateStatistics() {
        int total = listModel.getSize();
        long emergencyCount = 0;

        // Linear scan to count emergency spots
        for (int i = 0; i < listModel.size(); i++) {
            if (listModel.get(i).category.equalsIgnoreCase("Emergency")) {
                emergencyCount++;
            }
        }
        statusLabel.setText("Showing: " + total + " nodes | Critical Emergency Nodes: " + emergencyCount);
    }

    private void loadAttractions() {
        Attraction[] data = {
                new Attraction("Central Park", "Park", "AI-managed irrigation & solar lighting."),
                new Attraction("City Museum", "Cultural", "Digital archive with AR navigation."),
                new Attraction("Smart Metro", "Transport", "Automated ticketing & live tracking."),
                new Attraction("General Hospital", "Emergency", "Connected to smart ambulance grid."),
                new Attraction("Police HQ", "Emergency", "City-wide AI surveillance hub."),
                new Attraction("Smart Grid", "Utility", "Renewable energy distribution node."),
                new Attraction("Digital Library", "Education", "High-speed public Wi-Fi & e-books."),
                new Attraction("Fire Station", "Emergency", "Drones for rapid thermal scanning.")
        };
        for (Attraction a : data) {
            masterList.add(a);
            listModel.addElement(a);
        }
    }

    public static void main(String[] args) {
        if (AuthManager.authenticate()) {
            SwingUtilities.invokeLater(SmartCityDashboard::new);
        } else {
            System.exit(0);
        }
    }
}
package auth;

import javax.swing.*;

public class AuthManager {
    public static boolean authenticate() {
        JTextField userField = new JTextField();
        JPasswordField passField = new JPasswordField();
        Object[] message = { "Username:", userField, "Password:", passField };

        int option = JOptionPane.showConfirmDialog(null, message, "Login", JOptionPane.OK_CANCEL_OPTION);
        if (option == JOptionPane.OK_OPTION) {
            return "admin".equals(userField.getText()) && "123".equals(new String(passField.getPassword()));
        }
        return false;
    }
}
