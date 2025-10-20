package com.iotweb.servlet;

import java.io.IOException;
import java.io.PrintWriter;
import java.util.List;

import com.google.gson.Gson;
import com.iotweb.model.SensorReading;
import com.iotweb.store.InMemoryReadingStore;

import jakarta.servlet.ServletConfig;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@WebServlet(name = "RecentDataServlet", urlPatterns = "/api/recent")
public class RecentDataServlet extends HttpServlet {
  private transient InMemoryReadingStore store;
  private final Gson gson = new Gson();

  @Override
  public void init(ServletConfig config) throws ServletException {
    super.init(config);
    Object shared = getServletContext().getAttribute("readingStore");
    if (shared instanceof InMemoryReadingStore) {
      store = (InMemoryReadingStore) shared;
    } else {
      store = new InMemoryReadingStore(500);
      getServletContext().setAttribute("readingStore", store);
    }
  }

  @Override
  protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
    resp.setContentType("application/json");
    List<SensorReading> all = store.getAll();
    try (PrintWriter out = resp.getWriter()) {
      out.write(gson.toJson(all));
    }
  }
}


