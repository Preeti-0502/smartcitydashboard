package auth;

import javax.swing.*;

public class AuthManager {
    public static boolean authenticate() {
        JTextField userField = new JTextField();
        JPasswordField passField = new JPasswordField();

        // FIXED: userField and passField go in the array, not raw values
        Object[] message = { "Username:", userField, "Password:", passField };

        int option = JOptionPane.showConfirmDialog(null, message,
                "UrbanPulse — Login", JOptionPane.OK_CANCEL_OPTION);

        if (option == JOptionPane.OK_OPTION) {
            String username = userField.getText().trim();
            String password = new String(passField.getPassword());

            if (username.isEmpty() || password.isEmpty()) {
                JOptionPane.showMessageDialog(null,
                        "Username and password cannot be empty.",
                        "Login Error", JOptionPane.WARNING_MESSAGE);
                return false;
            }

            boolean success = "admin".equals(username) && "123".equals(password);
            if (!success) {
                JOptionPane.showMessageDialog(null,
                        "Invalid credentials. Access denied.",
                        "Authentication Failed", JOptionPane.ERROR_MESSAGE);
            }
            return success;
        }
        return false;
    }
}
package db;

import model.Attraction;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

public class DataManager {

    private static final String DB_URL  = "jdbc:mysql://localhost:3306/urbanpulse";
    private static final String DB_USER = "root";
    private static final String DB_PASS = "your_password_here";

    private static Connection getConnection() throws SQLException {
        return DriverManager.getConnection(DB_URL, DB_USER, DB_PASS);
    }

    public static List<Attraction> loadAllAttractions() {
        List<Attraction> list = new ArrayList<>();
        String sql = "SELECT name, category, description, latitude, longitude FROM attractions";
        try (Connection conn = getConnection();
             Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery(sql)) {
            while (rs.next()) {
                list.add(new Attraction(
                        rs.getString("name"),
                        rs.getString("category"),
                        rs.getString("description"),
                        rs.getDouble("latitude"),
                        rs.getDouble("longitude")
                ));
            }
        } catch (SQLException e) {
            // No MySQL set up yet — app uses fallback data automatically
            System.err.println("[DB] No database found, using in-memory data.");
        }
        return list;
    }
}
package emergency;

import model.Attraction;

import javax.swing.*;
import java.awt.*;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

public class SOSModule {

    private static final List<String> sosLog = new ArrayList<>();
    private static final DateTimeFormatter FORMATTER =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    public static void triggerSOS(JFrame parent, List<Attraction> allAttractions) {
        List<Attraction> emergencyNodes = new ArrayList<>();
        for (Attraction a : allAttractions) {
            // Using getCategory() — fixes private access error
            if ("Emergency".equalsIgnoreCase(a.getCategory())) {
                emergencyNodes.add(a);
            }
        }

        String timestamp = LocalDateTime.now().format(FORMATTER);
        sosLog.add("SOS TRIGGERED at " + timestamp);

        JPanel panel = new JPanel();
        panel.setLayout(new BoxLayout(panel, BoxLayout.Y_AXIS));
        panel.setBackground(new Color(255, 240, 240));

        JLabel titleLabel = new JLabel("  EMERGENCY SOS ACTIVATED  ");
        titleLabel.setFont(new Font("Monospaced", Font.BOLD, 16));
        titleLabel.setForeground(new Color(180, 0, 0));
        titleLabel.setAlignmentX(Component.CENTER_ALIGNMENT);
        panel.add(Box.createVerticalStrut(10));
        panel.add(titleLabel);
        panel.add(new JLabel("  Time: " + timestamp));
        panel.add(Box.createVerticalStrut(12));

        if (emergencyNodes.isEmpty()) {
            panel.add(new JLabel("  No emergency nodes registered."));
        } else {
            panel.add(new JLabel("  Nearest Emergency Nodes:"));
            panel.add(Box.createVerticalStrut(6));
            for (Attraction a : emergencyNodes) {
                // Using getName(), getCategory(), getDescription()
                JLabel lbl = new JLabel(
                        "  [" + a.getCategory().toUpperCase() + "]  "
                                + a.getName() + " — " + a.getDescription()
                );
                lbl.setFont(new Font("Monospaced", Font.PLAIN, 12));
                lbl.setForeground(new Color(100, 0, 0));
                panel.add(lbl);
                panel.add(Box.createVerticalStrut(4));
                sosLog.add("  Dispatching: " + a.getName());
            }
        }

        panel.add(Box.createVerticalStrut(10));
        JLabel note = new JLabel("  Dispatch signal sent to city control server.");
        note.setFont(new Font("SansSerif", Font.ITALIC, 11));
        note.setForeground(new Color(0, 100, 0));
        panel.add(note);
        panel.add(Box.createVerticalStrut(10));

        JOptionPane.showMessageDialog(parent, panel,
                "URBAN PULSE — SOS ALERT", JOptionPane.ERROR_MESSAGE);
    }

    public static void showLog(JFrame parent) {
        if (sosLog.isEmpty()) {
            JOptionPane.showMessageDialog(parent,
                    "No SOS events triggered yet.", "SOS Log",
                    JOptionPane.INFORMATION_MESSAGE);
            return;
        }
        JTextArea logArea = new JTextArea();
        logArea.setEditable(false);
        logArea.setFont(new Font("Monospaced", Font.PLAIN, 12));
        StringBuilder sb = new StringBuilder("=== SOS EVENT LOG ===\n\n");
        for (String entry : sosLog) sb.append(entry).append("\n");
        logArea.setText(sb.toString());
        JScrollPane scroll = new JScrollPane(logArea);
        scroll.setPreferredSize(new Dimension(480, 300));
        JOptionPane.showMessageDialog(parent, scroll,
                "SOS History Log", JOptionPane.PLAIN_MESSAGE);
    }
}
package gui;

import model.Attraction;

import javax.swing.*;
import javax.swing.border.TitledBorder;
import java.awt.*;
import java.awt.geom.Ellipse2D;
import java.util.List;

public class MapPanel extends JPanel {

    private List<Attraction> attractions;
    private Attraction highlighted;

    private static final double MIN_LAT = 29.90, MAX_LAT = 29.99;
    private static final double MIN_LON = 78.10, MAX_LON = 78.20;

    private static Color categoryColor(String category) {
        if (category == null) return new Color(120, 120, 120);
        switch (category.toLowerCase()) {
            case "emergency": return new Color(220, 50,  50);
            case "transport": return new Color(30,  130, 200);
            case "cultural":  return new Color(160, 80,  200);
            case "park":      return new Color(50,  170, 80);
            case "utility":   return new Color(230, 150, 30);
            case "education": return new Color(60,  160, 180);
            default:          return new Color(120, 120, 120);
        }
    }

    public MapPanel(List<Attraction> attractions) {
        this.attractions = attractions;
        setPreferredSize(new Dimension(380, 300));
        setBackground(new Color(235, 242, 248));
        setBorder(BorderFactory.createTitledBorder(
                BorderFactory.createLineBorder(new Color(180, 200, 220)),
                "City Map — Node Positions (Static Preview)",
                TitledBorder.LEFT, TitledBorder.TOP,
                new Font("SansSerif", Font.BOLD, 11),
                new Color(60, 100, 140)
        ));
    }

    public void highlight(Attraction a) {
        this.highlighted = a;
        repaint();
    }

    @Override
    protected void paintComponent(Graphics g) {
        super.paintComponent(g);
        Graphics2D g2 = (Graphics2D) g;
        g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING,
                RenderingHints.VALUE_ANTIALIAS_ON);

        int w = getWidth();
        int h = getHeight();
        int margin = 30;

        // Draw grid lines
        g2.setColor(new Color(200, 215, 230));
        g2.setStroke(new BasicStroke(0.5f));
        int gridLines = 8;
        for (int i = 0; i <= gridLines; i++) {
            int x = margin + (w - 2 * margin) * i / gridLines;
            int y = margin + (h - 2 * margin) * i / gridLines;
            g2.drawLine(x, margin, x, h - margin);
            g2.drawLine(margin, y, w - margin, y);
        }

        // Draw road lines through center
        g2.setColor(new Color(255, 255, 255, 160));
        g2.setStroke(new BasicStroke(3f));
        g2.drawLine(w / 2, margin, w / 2, h - margin);
        g2.drawLine(margin, h / 2, w - margin, h / 2);

        // Draw each attraction node
        for (Attraction a : attractions) {
            int[] pos = latLonToXY(
                    a.getLatitude(), a.getLongitude(), w, h, margin);
            int px = pos[0], py = pos[1];

            Color c = categoryColor(a.getCategory());
            boolean isHighlighted = (a == highlighted);

            // Draw glow ring if highlighted
            if (isHighlighted) {
                g2.setColor(new Color(
                        c.getRed(), c.getGreen(), c.getBlue(), 60));
                g2.fill(new Ellipse2D.Double(
                        px - 14, py - 14, 28, 28));
            }

            // Draw filled dot
            g2.setColor(isHighlighted ? c.darker() : c);
            int dotSize = isHighlighted ? 14 : 10;
            g2.fill(new Ellipse2D.Double(
                    px - dotSize / 2.0,
                    py - dotSize / 2.0,
                    dotSize, dotSize));

            // Draw white border around dot
            g2.setColor(Color.WHITE);
            g2.setStroke(new BasicStroke(1.5f));
            g2.draw(new Ellipse2D.Double(
                    px - dotSize / 2.0,
                    py - dotSize / 2.0,
                    dotSize, dotSize));

            // Draw node name label
            g2.setColor(new Color(30, 30, 30));
            g2.setFont(new Font("SansSerif",
                    isHighlighted ? Font.BOLD : Font.PLAIN, 10));
            g2.drawString(a.getName(), px + 8, py + 4);
        }

        // Draw legend at bottom
        drawLegend(g2, margin, h - margin + 5);
    }

    private void drawLegend(Graphics2D g2, int startX, int startY) {
        String[] labels = {"Emergency", "Transport", "Park", "Other"};
        Color[] colors = {
                new Color(220, 50,  50),
                new Color(30,  130, 200),
                new Color(50,  170, 80),
                new Color(120, 120, 120)
        };
        int x = startX;
        g2.setFont(new Font("SansSerif", Font.PLAIN, 9));
        for (int i = 0; i < labels.length; i++) {
            g2.setColor(colors[i]);
            g2.fillOval(x, startY - 6, 7, 7);
            g2.setColor(new Color(60, 60, 60));
            g2.drawString(labels[i], x + 10, startY);
            x += g2.getFontMetrics().stringWidth(labels[i]) + 22;
        }
    }

    private int[] latLonToXY(double lat, double lon,
                             int w, int h, int margin) {
        int usable_w = w - 2 * margin;
        int usable_h = h - 2 * margin;
        double latRange = MAX_LAT - MIN_LAT;
        double lonRange = MAX_LON - MIN_LON;

        int px, py;
        if (lat == 0 && lon == 0) {
            // Random position for nodes with no coordinates
            px = margin + (int)(Math.random() * usable_w);
            py = margin + (int)(Math.random() * usable_h);
        } else {
            px = margin + (int)(
                    (lon - MIN_LON) / lonRange * usable_w);
            py = margin + (int)(
                    (MAX_LAT - lat) / latRange * usable_h);
        }

        // Clamp to panel bounds
        px = Math.max(margin + 5, Math.min(px, w - margin - 5));
        py = Math.max(margin + 5, Math.min(py, h - margin - 20));
        return new int[]{px, py};
    }
}
package gui;

import model.Attraction;
import auth.AuthManager;
import emergency.SOSModule;
import db.DataManager;

import javax.swing.*;
import javax.swing.event.DocumentEvent;
import javax.swing.event.DocumentListener;
import java.awt.*;
import java.util.ArrayList;
import java.util.List;

public class SmartCity extends JFrame {

    private DefaultListModel<Attraction> listModel = new DefaultListModel<>();
    private JList<Attraction> attractionList;
    private JTextArea detailsArea;
    private JTextField searchField;
    private JLabel statusLabel;
    private MapPanel mapPanel;
    private List<Attraction> masterList = new ArrayList<>();

    // Modern dark theme colors
    private static final Color BG_DARK    = new Color(15, 20, 35);
    private static final Color BG_MEDIUM  = new Color(22, 30, 50);
    private static final Color ACCENT     = new Color(0, 210, 180);
    private static final Color TEXT_WHITE = new Color(220, 235, 255);
    private static final Color TEXT_MUTED = new Color(100, 130, 170);
    private static final Color DANGER     = new Color(220, 50, 50);

    public SmartCity() {
        setTitle("UrbanPulse — Smart City Information System");
        setSize(1100, 680);
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setLayout(new BorderLayout(0, 0));
        getContentPane().setBackground(BG_DARK);

        loadAttractions();

        // ── NORTH: Header bar ─────────────────────────
        JPanel headerPanel = new JPanel(new BorderLayout());
        headerPanel.setBackground(new Color(8, 12, 25));
        headerPanel.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createMatteBorder(0, 0, 1, 0,
                        new Color(0, 80, 70)),
                BorderFactory.createEmptyBorder(14, 20, 14, 20)));

        // Left side - Logo and title
        JPanel logoPanel = new JPanel();
        logoPanel.setLayout(new BoxLayout(
                logoPanel, BoxLayout.Y_AXIS));
        logoPanel.setBackground(new Color(8, 12, 25));

        JLabel logoLabel = new JLabel("  URBANPULSE");
        logoLabel.setFont(new Font("SansSerif", Font.BOLD, 22));
        logoLabel.setForeground(ACCENT);

        JLabel tagLabel = new JLabel(
                "  Smart City Information System");
        tagLabel.setFont(new Font("SansSerif", Font.PLAIN, 11));
        tagLabel.setForeground(TEXT_MUTED);

        logoPanel.add(logoLabel);
        logoPanel.add(tagLabel);

        // Right side - Search + buttons
        JPanel rightPanel = new JPanel(
                new FlowLayout(FlowLayout.RIGHT, 10, 0));
        rightPanel.setBackground(new Color(8, 12, 25));

        searchField = new JTextField(20);
        searchField.setBackground(new Color(25, 35, 58));
        searchField.setForeground(TEXT_WHITE);
        searchField.setCaretColor(ACCENT);
        searchField.setFont(new Font("SansSerif", Font.PLAIN, 13));
        searchField.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createLineBorder(
                        new Color(0, 100, 90), 1),
                BorderFactory.createEmptyBorder(7, 12, 7, 12)));

        JLabel searchLabel = new JLabel("Search:");
        searchLabel.setForeground(ACCENT);
        searchLabel.setFont(new Font("SansSerif", Font.BOLD, 12));

        JButton sosButton = new JButton("SOS EMERGENCY");
        sosButton.setBackground(DANGER);
        sosButton.setForeground(Color.WHITE);
        sosButton.setFont(new Font("SansSerif", Font.BOLD, 12));
        sosButton.setFocusPainted(false);
        sosButton.setBorder(BorderFactory.createEmptyBorder(
                8, 16, 8, 16));
        sosButton.setCursor(new Cursor(Cursor.HAND_CURSOR));
        sosButton.addActionListener(
                e -> SOSModule.triggerSOS(this, masterList));

        JButton logButton = new JButton("SOS Log");
        logButton.setBackground(new Color(30, 55, 100));
        logButton.setForeground(TEXT_WHITE);
        logButton.setFont(new Font("SansSerif", Font.PLAIN, 12));
        logButton.setFocusPainted(false);
        logButton.setBorder(BorderFactory.createEmptyBorder(
                8, 14, 8, 14));
        logButton.setCursor(new Cursor(Cursor.HAND_CURSOR));
        logButton.addActionListener(
                e -> SOSModule.showLog(this));

        rightPanel.add(searchLabel);
        rightPanel.add(searchField);
        rightPanel.add(Box.createHorizontalStrut(8));
        rightPanel.add(sosButton);
        rightPanel.add(logButton);

        headerPanel.add(logoPanel, BorderLayout.WEST);
        headerPanel.add(rightPanel, BorderLayout.EAST);
        add(headerPanel, BorderLayout.NORTH);

        // ── WEST: City node list ──────────────────────
        attractionList = new JList<>(listModel);
        attractionList.setBackground(BG_MEDIUM);
        attractionList.setForeground(TEXT_WHITE);
        attractionList.setSelectionBackground(
                new Color(0, 160, 140));
        attractionList.setSelectionForeground(Color.WHITE);
        attractionList.setFont(
                new Font("SansSerif", Font.PLAIN, 13));
        attractionList.setFixedCellHeight(38);
        attractionList.setBorder(
                BorderFactory.createEmptyBorder(6, 10, 6, 10));

        // Cell renderer with category icons
        attractionList.setCellRenderer(
                new DefaultListCellRenderer() {
                    @Override
                    public Component getListCellRendererComponent(
                            JList<?> list, Object value,
                            int index, boolean isSelected,
                            boolean cellHasFocus) {
                        JLabel label = (JLabel) super
                                .getListCellRendererComponent(
                                        list, value, index,
                                        isSelected, cellHasFocus);
                        if (value instanceof Attraction) {
                            Attraction a = (Attraction) value;
                            label.setText("  "
                                    + getCategoryIcon(a.getCategory())
                                    + "  " + a.getName());
                            label.setFont(new Font(
                                    "SansSerif", Font.PLAIN, 13));
                        }
                        if (isSelected) {
                            label.setBackground(
                                    new Color(0, 160, 140));
                            label.setForeground(Color.WHITE);
                        } else {
                            label.setBackground(BG_MEDIUM);
                            label.setForeground(TEXT_WHITE);
                        }
                        label.setOpaque(true);
                        return label;
                    }
                });

        JScrollPane listScroll = new JScrollPane(attractionList);
        listScroll.setPreferredSize(new Dimension(230, 0));
        listScroll.setBorder(BorderFactory.createMatteBorder(
                0, 0, 0, 1, new Color(0, 80, 70)));
        listScroll.getViewport().setBackground(BG_MEDIUM);

        JPanel listTitlePanel = new JPanel(new BorderLayout());
        listTitlePanel.setBackground(new Color(12, 18, 32));
        listTitlePanel.setBorder(
                BorderFactory.createEmptyBorder(8, 12, 8, 12));
        JLabel listTitle = new JLabel("CITY NODES");
        listTitle.setFont(new Font("SansSerif", Font.BOLD, 11));
        listTitle.setForeground(ACCENT);
        listTitlePanel.add(listTitle);

        JPanel westPanel = new JPanel(new BorderLayout());
        westPanel.setBackground(BG_MEDIUM);
        westPanel.add(listTitlePanel, BorderLayout.NORTH);
        westPanel.add(listScroll, BorderLayout.CENTER);
        add(westPanel, BorderLayout.WEST);

        // ── CENTER: Details + Map ─────────────────────
        detailsArea = new JTextArea(
                "Welcome! Select a city node to view Smart City details.");
        detailsArea.setEditable(false);
        detailsArea.setFont(new Font("Monospaced", Font.PLAIN, 13));
        detailsArea.setMargin(new Insets(16, 16, 16, 16));
        detailsArea.setBackground(BG_MEDIUM);
        detailsArea.setForeground(new Color(160, 200, 255));
        detailsArea.setLineWrap(true);
        detailsArea.setWrapStyleWord(true);

        JScrollPane detailsScroll = new JScrollPane(detailsArea);
        detailsScroll.getViewport().setBackground(BG_MEDIUM);
        detailsScroll.setBorder(null);

        JPanel detailsTitlePanel = new JPanel(new BorderLayout());
        detailsTitlePanel.setBackground(new Color(12, 18, 32));
        detailsTitlePanel.setBorder(
                BorderFactory.createEmptyBorder(8, 12, 8, 12));
        JLabel detailsTitle = new JLabel("NODE DETAILS");
        detailsTitle.setFont(new Font("SansSerif", Font.BOLD, 11));
        detailsTitle.setForeground(ACCENT);
        detailsTitlePanel.add(detailsTitle);

        JPanel detailsPanel = new JPanel(new BorderLayout());
        detailsPanel.setBackground(BG_MEDIUM);
        detailsPanel.add(detailsTitlePanel, BorderLayout.NORTH);
        detailsPanel.add(detailsScroll, BorderLayout.CENTER);

        mapPanel = new MapPanel(masterList);

        JSplitPane splitPane = new JSplitPane(
                JSplitPane.VERTICAL_SPLIT,
                detailsPanel,
                mapPanel);
        splitPane.setResizeWeight(0.45);
        splitPane.setDividerSize(4);
        splitPane.setBackground(BG_DARK);
        splitPane.setBorder(null);
        add(splitPane, BorderLayout.CENTER);

        // ── SOUTH: Status bar ─────────────────────────
        statusLabel = new JLabel();
        statusLabel.setForeground(ACCENT);
        statusLabel.setFont(new Font("SansSerif", Font.PLAIN, 11));
        updateStatistics();

        JLabel versionLabel = new JLabel(
                "v0.4-alpha  |  MVC  |  Java Swing");
        versionLabel.setFont(new Font("SansSerif", Font.PLAIN, 10));
        versionLabel.setForeground(TEXT_MUTED);

        JPanel statusPanel = new JPanel(new BorderLayout());
        statusPanel.setBackground(new Color(8, 12, 25));
        statusPanel.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createMatteBorder(1, 0, 0, 0,
                        new Color(0, 80, 70)),
                BorderFactory.createEmptyBorder(7, 16, 7, 16)));
        statusPanel.add(statusLabel, BorderLayout.WEST);
        statusPanel.add(versionLabel, BorderLayout.EAST);
        add(statusPanel, BorderLayout.SOUTH);

        // ── Events ────────────────────────────────────
        attractionList.addListSelectionListener(e -> {
            if (e.getValueIsAdjusting()) return;
            Attraction selected = attractionList.getSelectedValue();
            if (selected != null) {
                showAttractionDetails(selected);
                mapPanel.highlight(selected);
            }
        });

        searchField.getDocument().addDocumentListener(
                new DocumentListener() {
                    public void insertUpdate(DocumentEvent e)  { performSearch(); }
                    public void removeUpdate(DocumentEvent e)  { performSearch(); }
                    public void changedUpdate(DocumentEvent e) { performSearch(); }
                });

        setLocationRelativeTo(null);
        setVisible(true);
    }

    private String getCategoryIcon(String category) {
        if (category == null) return "•";
        switch (category.toLowerCase()) {
            case "emergency": return "[!]";
            case "transport": return "[T]";
            case "park":      return "[P]";
            case "cultural":  return "[C]";
            case "utility":   return "[U]";
            case "education": return "[E]";
            default:          return "[*]";
        }
    }

    private void showAttractionDetails(Attraction a) {
        String name     = a.getName()        != null ? a.getName()        : "Unknown";
        String category = a.getCategory()    != null ? a.getCategory()    : "N/A";
        String desc     = a.getDescription() != null ? a.getDescription() : "No details available.";
        boolean isEmergency = "Emergency".equalsIgnoreCase(category);

        detailsArea.setText(
                ">> SMART CITY NODE INFO <<\n" +
                        "─────────────────────────────────────────\n" +
                        "LOCATION : " + name.toUpperCase() + "\n" +
                        "TYPE     : " + category +
                        (isEmergency ? "  !! CRITICAL NODE" : "") + "\n" +
                        "STATUS   : Active & Connected\n" +
                        "DETAILS  : " + desc + "\n\n" +
                        "COORDS   : " + String.format(
                        "%.4f N, %.4f E",
                        a.getLatitude(), a.getLongitude()) + "\n" +
                        "─────────────────────────────────────────\n" +
                        (isEmergency
                                ? "-> Press [SOS EMERGENCY] to dispatch.\n"
                                : "")
        );
    }

    private void performSearch() {
        String query = searchField.getText().trim().toLowerCase();
        listModel.clear();
        for (Attraction a : masterList) {
            String name     = a.getName()     != null ? a.getName().toLowerCase()     : "";
            String category = a.getCategory() != null ? a.getCategory().toLowerCase() : "";
            if (name.contains(query) || category.contains(query)) {
                listModel.addElement(a);
            }
        }
        updateStatistics();
    }

    private void updateStatistics() {
        int total = listModel.getSize();
        long emergencyCount = 0;
        for (int i = 0; i < total; i++) {
            if ("Emergency".equalsIgnoreCase(
                    listModel.get(i).getCategory())) {
                emergencyCount++;
            }
        }
        statusLabel.setText(
                "Showing: " + total + " nodes  |  " +
                        "Critical Emergency Nodes: " + emergencyCount +
                        "  |  DB: In-Memory Mode"
        );
    }

    private void loadAttractions() {
        List<Attraction> dbData = DataManager.loadAllAttractions();
        if (!dbData.isEmpty()) {
            masterList.addAll(dbData);
        } else {
            loadFallbackAttractions();
        }
        for (Attraction a : masterList) {
            listModel.addElement(a);
        }
    }

    private void loadFallbackAttractions() {
        Attraction[] data = {
                new Attraction("Central Park",     "Park",
                        "AI-managed irrigation & solar lighting.",  29.9630, 78.1630),
                new Attraction("City Museum",      "Cultural",
                        "Digital archive with AR navigation.",      29.9650, 78.1550),
                new Attraction("Smart Metro",      "Transport",
                        "Automated ticketing & live tracking.",     29.9580, 78.1700),
                new Attraction("General Hospital", "Emergency",
                        "Connected to smart ambulance grid.",       29.9610, 78.1480),
                new Attraction("Police HQ",        "Emergency",
                        "City-wide AI surveillance hub.",           29.9570, 78.1590),
                new Attraction("Smart Grid",       "Utility",
                        "Renewable energy distribution node.",      29.9540, 78.1640),
                new Attraction("Digital Library",  "Education",
                        "High-speed public Wi-Fi & e-books.",       29.9600, 78.1720),
                new Attraction("Fire Station",     "Emergency",
                        "Drones for rapid thermal scanning.",       29.9660, 78.1510)
        };
        for (Attraction a : data) {
            masterList.add(a);
        }
    }

    public static void main(String[] args) {
        try {
            UIManager.setLookAndFeel(
                    UIManager.getSystemLookAndFeelClassName());
        } catch (Exception ignored) {}

        if (AuthManager.authenticate()) {
            SwingUtilities.invokeLater(SmartCity::new);
        } else {
            System.exit(0);
        }
    }
}
package model;

public class Attraction {
    private String name, category, description;
    private double latitude, longitude;

    public Attraction() {
        this.name = "";
        this.category = "";
        this.description = "";
        this.latitude = 0.0;
        this.longitude = 0.0;
    }

    public Attraction(String name, String category, String description) {
        this.name = name;
        this.category = category;
        this.description = description;
        this.latitude = 0.0;
        this.longitude = 0.0;
    }

    public Attraction(String name, String category, String description,
                      double latitude, double longitude) {
        this.name = name;
        this.category = category;
        this.description = description;
        this.latitude = latitude;
        this.longitude = longitude;
    }

    @Override
    public String toString() { return name; }

    public String getName()                    { return name; }
    public void setName(String name)           { this.name = name; }
    public String getCategory()                { return category; }
    public void setCategory(String category)   { this.category = category; }
    public String getDescription()             { return description; }
    public void setDescription(String desc)    { this.description = desc; }
    public double getLatitude()                { return latitude; }
    public void setLatitude(double latitude)   { this.latitude = latitude; }
    public double getLongitude()               { return longitude; }
    public void setLongitude(double longitude) { this.longitude = longitude; }
}
